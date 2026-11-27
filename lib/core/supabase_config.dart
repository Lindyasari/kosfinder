import 'package:supabase_flutter/supabase_flutter.dart';

const String _envSupabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _envSupabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Menyimpan konfigurasi koneksi Supabase yang dibaca dari `--dart-define`.
class SupabaseConfig {
  const SupabaseConfig({
    required this.url,
    required this.anonKey,
  });

  /// Membaca konfigurasi dari variabel `--dart-define` saat kompilasi.
  factory SupabaseConfig.fromEnvironment() {
    return SupabaseConfig(
      url: _envSupabaseUrl.trim(),
      anonKey: _envSupabaseAnonKey.trim(),
    );
  }

  final String url;
  final String anonKey;

  bool get isValid => validate() == null;

  /// Mengembalikan pesan error jika konfigurasi belum lengkap atau tidak valid.
  String? validate() {
    if (url.isEmpty) {
      return 'SUPABASE_URL belum diatur. Jalankan dengan --dart-define atau --dart-define-from-file=.env.';
    }

    final uri = Uri.tryParse(url);
    if (uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      return 'Format SUPABASE_URL tidak valid. Gunakan URL http/https yang benar.';
    }

    if (anonKey.isEmpty) {
      return 'SUPABASE_ANON_KEY belum diatur. Jalankan dengan --dart-define atau --dart-define-from-file=.env.';
    }

    return null;
  }
}

/// Menginisialisasi Supabase secara aman dan mengembalikan pesan error jika gagal.
Future<String?> initializeSupabase(SupabaseConfig config) async {
  final validationError = config.validate();
  if (validationError != null) {
    return validationError;
  }

  try {
    await Supabase.initialize(
      url: config.url,
      publishableKey: config.anonKey,
    );
    return null;
  } catch (error) {
    return 'Gagal menginisialisasi koneksi Supabase: $error';
  }
}
