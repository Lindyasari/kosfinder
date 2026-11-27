-- KosFinder v1 Initial Schema & Row Level Security (RLS) Policies

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Profiles (1:1 dengan auth.users, peran tetap dipilih saat registrasi)
CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role text NOT NULL CHECK (role IN ('pencari_kos', 'pemilik_kos')),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profiles_select_own"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (auth.uid() = id);

-- Trigger otomatis membuat profil saat user baru mendaftar
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  selected_role text;
BEGIN
  selected_role := COALESCE(NEW.raw_user_meta_data->>'role', 'pencari_kos');
  IF selected_role NOT IN ('pencari_kos', 'pemilik_kos') THEN
    RAISE EXCEPTION 'Peran tidak valid: %', selected_role;
  END IF;

  INSERT INTO public.profiles (id, role)
  VALUES (NEW.id, selected_role);

  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- 2. Kos Listings
CREATE TABLE public.kos (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  name text NOT NULL CHECK (char_length(trim(name)) > 0),
  address text NOT NULL CHECK (char_length(trim(address)) > 0),
  distance_meters integer NOT NULL CHECK (distance_meters >= 0),
  monthly_price integer NOT NULL CHECK (monthly_price > 0),
  kos_type text NOT NULL CHECK (kos_type IN ('Putra', 'Putri', 'Campur')),
  facilities text[] NOT NULL DEFAULT '{}',
  availability_status text NOT NULL DEFAULT 'Tersedia' CHECK (availability_status IN ('Tersedia', 'Penuh')),
  whatsapp_number text NOT NULL CHECK (whatsapp_number ~ '^62[0-9]{8,15}$'),
  latitude double precision,
  longitude double precision,
  photo_urls text[] NOT NULL CHECK (cardinality(photo_urls) BETWEEN 1 AND 3),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_kos_owner_id ON public.kos(owner_id);
CREATE INDEX idx_kos_monthly_price ON public.kos(monthly_price);
CREATE INDEX idx_kos_created_at ON public.kos(created_at DESC);

CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_kos_updated_at
  BEFORE UPDATE ON public.kos
  FOR EACH ROW
  EXECUTE FUNCTION public.set_updated_at();

ALTER TABLE public.kos ENABLE ROW LEVEL SECURITY;

-- Siapa saja (termasuk guest/anon) boleh melihat daftar & detail kos
CREATE POLICY "kos_select_public"
  ON public.kos
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- Hanya pemilik_kos terautentikasi yang boleh menambah kos atas namanya sendiri
CREATE POLICY "kos_insert_owner"
  ON public.kos
  FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = owner_id
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );

-- Hanya pemilik asli yang boleh mengubah kos miliknya
CREATE POLICY "kos_update_own"
  ON public.kos
  FOR UPDATE
  TO authenticated
  USING (
    auth.uid() = owner_id
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  )
  WITH CHECK (
    auth.uid() = owner_id
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );

-- Hanya pemilik asli yang boleh menghapus kos miliknya
CREATE POLICY "kos_delete_own"
  ON public.kos
  FOR DELETE
  TO authenticated
  USING (
    auth.uid() = owner_id
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );

-- 3. Favorites (terhubung ke profiles & kos dengan ON DELETE CASCADE)
CREATE TABLE public.favorites (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  kos_id uuid NOT NULL REFERENCES public.kos(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, kos_id)
);

CREATE INDEX idx_favorites_user_id ON public.favorites(user_id);

ALTER TABLE public.favorites ENABLE ROW LEVEL SECURITY;

CREATE POLICY "favorites_select_own"
  ON public.favorites
  FOR SELECT
  TO authenticated
  USING (auth.uid() = user_id);

CREATE POLICY "favorites_insert_own"
  ON public.favorites
  FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pencari_kos'
    )
  );

CREATE POLICY "favorites_delete_own"
  ON public.favorites
  FOR DELETE
  TO authenticated
  USING (auth.uid() = user_id);

-- 4. Storage Bucket & Policies untuk foto kos (maks 2 MB dikontrol/validasi aplikasi, akses folder per owner_id)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'kos-photos',
  'kos-photos',
  true,
  2097152,
  ARRAY['image/jpeg', 'image/png']
)
ON CONFLICT (id) DO NOTHING;

CREATE POLICY "kos_photos_select_public"
  ON storage.objects
  FOR SELECT
  TO anon, authenticated
  USING (bucket_id = 'kos-photos');

CREATE POLICY "kos_photos_insert_owner"
  ON storage.objects
  FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'kos-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );

CREATE POLICY "kos_photos_update_own"
  ON storage.objects
  FOR UPDATE
  TO authenticated
  USING (
    bucket_id = 'kos-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );

CREATE POLICY "kos_photos_delete_own"
  ON storage.objects
  FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'kos-photos'
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = auth.uid() AND p.role = 'pemilik_kos'
    )
  );
