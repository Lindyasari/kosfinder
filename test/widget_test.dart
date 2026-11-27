import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kosfinder/app.dart';
import 'package:kosfinder/core/external_launcher.dart';
import 'package:kosfinder/core/location_helper.dart';
import 'package:kosfinder/core/supabase_config.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/widgets/kos_filter_sheet.dart';
import 'package:provider/provider.dart';

class _FakeKosRepository implements KosRepository {
  _FakeKosRepository(this.onFetch);

  final Future<List<Kos>> Function() onFetch;

  @override
  Future<List<Kos>> fetchKosList() => onFetch();
}

class _FakeCrudKosRepository implements OwnerKosRepository {
  _FakeCrudKosRepository({List<Kos>? initialItems})
      : items = List<Kos>.from(initialItems ?? const <Kos>[]);

  final List<Kos> items;
  int _counter = 0;

  @override
  Future<List<Kos>> fetchKosList() async => List<Kos>.from(items);

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async =>
      items.where((kos) => kos.ownerId == ownerId).toList();

  @override
  Future<String> uploadKosPhoto({
    required String ownerId,
    required KosPhotoUpload photo,
  }) async {
    _counter++;
    return 'https://example.supabase.co/storage/v1/object/public/kos-photos/$ownerId/${_counter}_${photo.fileName}';
  }

  @override
  Future<void> deleteKosPhotoByUrl(String publicUrl) async {}

  @override
  Future<Kos> createKos(Kos kos) async {
    _counter++;
    final created = kos.copyWith(id: 'kos-new-$_counter');
    items.insert(0, created);
    return created;
  }

  @override
  Future<Kos> updateKos(Kos kos) async {
    final index = items.indexWhere((e) => e.id == kos.id);
    items[index] = kos;
    return kos;
  }

  @override
  Future<Kos> updateAvailabilityStatus({
    required String kosId,
    required String ownerId,
    required String status,
  }) async {
    final index = items.indexWhere((e) => e.id == kosId && e.ownerId == ownerId);
    final updated = items[index].copyWith(availabilityStatus: status);
    items[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
    items.removeWhere((e) => e.id == kosId && e.ownerId == ownerId);
  }
}

class _FakeLocationGateway implements LocationGateway {
  const _FakeLocationGateway();

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<LocationPermission> requestPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<GpsCoordinates> getCurrentPosition() async => const GpsCoordinates(
        latitude: -8.1165,
        longitude: 115.0882,
      );
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.shouldFailNetwork = false,
    UserProfile? initialProfile,
  }) : _current = initialProfile;

  final bool shouldFailNetwork;
  UserProfile? _current;
  UserRole? lastRegisteredRole;

  @override
  Future<UserProfile?> getCurrentProfile() async => _current;

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (shouldFailNetwork) {
      throw const SocketException('Offline');
    }
    _current = UserProfile(
      id: 'owner-1',
      email: email,
      role: UserRole.pemilikKos,
      createdAt: DateTime.utc(2026, 11, 27),
    );
    return _current!;
  }

  @override
  Future<UserProfile> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (shouldFailNetwork) {
      throw const SocketException('Offline');
    }
    lastRegisteredRole = role;
    _current = UserProfile(
      id: 'user-new',
      email: email,
      role: role,
      createdAt: DateTime.utc(2026, 11, 27),
    );
    return _current!;
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }
}

class _FailingExternalLauncher implements ExternalLauncher {
  const _FailingExternalLauncher();

  @override
  Future<bool> launchExternalUrl(Uri uri) async => false;
}

Kos _sampleKos() {
  return Kos(
    id: 'kos-1',
    ownerId: 'owner-1',
    name: 'Kos Melati Kampus',
    address: 'Jl. Udayana No. 12',
    distanceMeters: 500,
    monthlyPrice: 850000,
    kosType: 'Putri',
    facilities: const ['WiFi', 'AC'],
    availabilityStatus: 'Tersedia',
    whatsappNumber: '6281234567890',
    photoUrls: const [],
    createdAt: DateTime.utc(2026, 11, 27),
    updatedAt: DateTime.utc(2026, 11, 27),
  );
}

const _validConfig = SupabaseConfig(
  url: 'https://contoh-proyek.supabase.co',
  anonKey: 'anon-key-contoh',
);

void main() {
  testWidgets('Menampilkan pesan error konfigurasi saat configError ada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const KosFinderApp(
        configError: 'SUPABASE_URL belum diatur.',
      ),
    );

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Konfigurasi Supabase Diperlukan'), findsOneWidget);
    expect(find.text('SUPABASE_URL belum diatur.'), findsOneWidget);
  });

  testWidgets('HomeKosListScreen menampilkan daftar kos dari repository', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(
          () async => <Kos>[_sampleKos()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Kos Melati Kampus'), findsOneWidget);
    expect(find.text('Rp 850.000 / bulan'), findsOneWidget);
    expect(find.text('Jl. Udayana No. 12 • 500 m'), findsOneWidget);
    expect(find.text('Putri'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
  });

  testWidgets('HomeKosListScreen menampilkan empty state ketika data kosong', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum Ada Kos Tersedia'), findsOneWidget);
    expect(find.text('Muat Ulang'), findsOneWidget);
  });

  testWidgets('HomeKosListScreen menampilkan tombol Coba Lagi saat koneksi gagal',
      (WidgetTester tester) async {
    var attempt = 0;
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(() async {
          attempt++;
          if (attempt == 1) {
            throw const SocketException('Offline');
          }
          return <Kos>[_sampleKos()];
        }),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gagal Memuat Data'), findsOneWidget);
    expect(find.text('Coba Lagi'), findsOneWidget);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati Kampus'), findsOneWidget);
  });

  testWidgets('Navigasi ke AboutScreen menampilkan NIM dan Nama pengembang', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(find.text('Tentang Aplikasi'), findsOneWidget);
    expect(find.text('2415051017 - Ni Komang Tri Lindyasari'), findsOneWidget);
  });

  testWidgets('Tap kartu kos membuka KosDetailScreen dengan aksi Maps dan WA',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(
          () async => <Kos>[_sampleKos()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cardTitle = find.text('Kos Melati Kampus');
    await tester.ensureVisible(cardTitle);
    await tester.pumpAndSettle();
    await tester.tap(cardTitle);
    await tester.pumpAndSettle();

    expect(find.text('Buka di Google Maps'), findsOneWidget);
    expect(find.text('Hubungi Pemilik via WhatsApp'), findsOneWidget);
    expect(find.text('500 m'), findsOneWidget);
    expect(find.text('Jl. Udayana No. 12'), findsOneWidget);
  });

  testWidgets('KosDetailScreen menampilkan SnackBar saat WhatsApp gagal dibuka',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: KosDetailScreen(
          kos: _sampleKos(),
          externalLauncher: const _FailingExternalLauncher(),
        ),
      ),
    );

    final whatsappButton = find.text('Hubungi Pemilik via WhatsApp');
    await tester.ensureVisible(whatsappButton);
    await tester.pumpAndSettle();
    await tester.tap(whatsappButton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Gagal membuka WhatsApp. Pastikan WhatsApp terpasang di perangkat.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Pencarian kata kunci menampilkan Kos Tidak Ditemukan dan Reset Filter',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(
          () async => <Kos>[_sampleKos()],
        ),
      ),
    );
    await tester.pumpAndSettle();

    final searchField = find.byType(TextField);
    await tester.enterText(searchField, 'Tidak Ada');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    expect(find.text('Kos Tidak Ditemukan'), findsOneWidget);
    expect(find.text('Reset Filter'), findsOneWidget);

    await tester.tap(find.text('Reset Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati Kampus'), findsOneWidget);
  });

  testWidgets('KosFilterSheet menerapkan filter tipe dan urutan harga termurah',
      (WidgetTester tester) async {
    final kosPutra = Kos(
      id: 'kos-2',
      ownerId: 'owner-2',
      name: 'Kos Putra Hemat',
      address: 'Jl. Ahmad Yani No. 8',
      distanceMeters: 700,
      monthlyPrice: 600000,
      kosType: 'Putra',
      facilities: const ['WiFi'],
      availabilityStatus: 'Tersedia',
      whatsappNumber: '6289876543210',
      photoUrls: const [],
      createdAt: DateTime.utc(2026, 11, 28),
      updatedAt: DateTime.utc(2026, 11, 28),
    );

    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(
          () async => <Kos>[_sampleKos(), kosPutra],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();

    expect(find.text('Filter & Urutkan Kos'), findsOneWidget);

    final sheet = find.byType(KosFilterSheet);
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Harga Termurah')),
    );
    await tester.tap(
      find.descendant(of: sheet, matching: find.text('Putra')),
    );
    await tester.pumpAndSettle();

    final applyButton = find.descendant(
      of: sheet,
      matching: find.text('Terapkan Filter'),
    );
    await tester.ensureVisible(applyButton);
    await tester.pumpAndSettle();
    await tester.tap(applyButton);
    await tester.pumpAndSettle();

    expect(find.text('Termurah'), findsOneWidget);
    expect(find.text('Kos Putra Hemat'), findsOneWidget);
    expect(find.text('Kos Melati Kampus'), findsNothing);
  });

  testWidgets('Alur Masuk dan Keluar melalui LoginScreen di HomeKosListScreen',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk ke KosFinder'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'pemilik@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text('Masuk sebagai pemilik@example.com (Pemilik Kos)'),
      findsOneWidget,
    );
    expect(find.text('Keluar'), findsOneWidget);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
  });

  testWidgets(
      'RegisterScreen memilih peran Pemilik Kos dan menangani error koneksi',
      (WidgetTester tester) async {
    final fakeAuth = _FakeAuthRepository();

    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: fakeAuth,
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Belum punya akun? Daftar di sini'));
    await tester.pumpAndSettle();

    expect(find.text('Buat Akun KosFinder'), findsOneWidget);
    await tester.tap(find.text('Pemilik Kos'));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'owner.baru@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Konfirmasi Password'),
      'password123',
    );

    final registerButton = find.widgetWithText(FilledButton, 'Daftar');
    await tester.ensureVisible(registerButton);
    await tester.pumpAndSettle();
    await tester.tap(registerButton);
    await tester.pumpAndSettle();

    expect(fakeAuth.lastRegisteredRole, UserRole.pemilikKos);
    expect(
      find.text('Masuk sebagai owner.baru@example.com (Pemilik Kos)'),
      findsOneWidget,
    );
  });

  testWidgets('LoginScreen menampilkan error koneksi saat offline tanpa crash',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(shouldFailNetwork: true),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'pemilik@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Gagal terhubung ke internet. Periksa koneksi Anda lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Coba Lagi'), findsOneWidget);
  });

  testWidgets(
      'Pemilik Kos dapat membuka OwnerKosListScreen dan hanya melihat kos miliknya',
      (WidgetTester tester) async {
    final otherOwnerKos = Kos(
      id: 'kos-other',
      ownerId: 'owner-2',
      name: 'Kos Pemilik Lain',
      address: 'Jl. Kartini No. 9',
      distanceMeters: 800,
      monthlyPrice: 950000,
      kosType: 'Campur',
      facilities: const ['WiFi'],
      availabilityStatus: 'Tersedia',
      whatsappNumber: '6289876543210',
      photoUrls: const [],
      createdAt: DateTime.utc(2026, 11, 27),
      updatedAt: DateTime.utc(2026, 11, 27),
    );

    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(
          initialProfile: UserProfile(
            id: 'owner-1',
            email: 'pemilik@example.com',
            role: UserRole.pemilikKos,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ),
        kosRepository: _FakeKosRepository(
          () async => <Kos>[_sampleKos(), otherOwnerKos],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola Kos'), findsOneWidget);
    await tester.tap(find.text('Kelola Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Kelola Kos Saya'), findsOneWidget);
    expect(find.text('Kos Melati Kampus'), findsOneWidget);
    expect(find.text('Kos Pemilik Lain'), findsNothing);
  });

  testWidgets(
      'Role guard menolak Pencari Kos dan Guest mengakses area pemilik',
      (WidgetTester tester) async {
    // Uji role Pencari Kos
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(
          initialProfile: UserProfile(
            id: 'seeker-1',
            email: 'mhs@example.com',
            role: UserRole.pencariKos,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola Kos'), findsNothing);

    final BuildContext seekerContext =
        tester.element(find.text('KosFinder'));
    Navigator.of(seekerContext).pushNamed(KosFinderApp.ownerKosRoute);
    await tester.pumpAndSettle();

    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(
      find.text(
        'Halaman ini hanya dapat diakses oleh pengguna dengan peran Pemilik Kos.',
      ),
      findsOneWidget,
    );

    // Uji mode Guest
    await tester.pumpWidget(
      KosFinderApp(
        key: const ValueKey<String>('guest_app'),
        config: _validConfig,
        authRepository: _FakeAuthRepository(),
        kosRepository: _FakeKosRepository(() async => const <Kos>[]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kelola Kos'), findsNothing);

    final BuildContext guestContext =
        tester.element(find.text('KosFinder'));
    Navigator.of(guestContext).pushNamed(KosFinderApp.ownerKosRoute);
    await tester.pumpAndSettle();

    expect(find.text('Akses Ditolak'), findsOneWidget);
    expect(find.text('Masuk sebagai Pemilik Kos'), findsOneWidget);
  });

  testWidgets(
      'KosFormScreen memvalidasi input, mengambil GPS opsional, dan menambah kos',
      (WidgetTester tester) async {
    final crudRepo = _FakeCrudKosRepository();
    final ownerProfile = UserProfile(
      id: 'owner-1',
      email: 'pemilik@example.com',
      role: UserRole.pemilikKos,
      createdAt: DateTime.utc(2026, 11, 27),
    );
    final authProvider = AuthProvider(
      repository: _FakeAuthRepository(initialProfile: ownerProfile),
    );
    await authProvider.restoreSession();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<KosListProvider>(
            create: (_) => KosListProvider(repository: crudRepo),
          ),
          ChangeNotifierProvider<OwnerKosProvider>(
            create: (_) => OwnerKosProvider(repository: crudRepo),
          ),
        ],
        child: MaterialApp(
          home: KosFormScreen(
            locationHelper: const LocationHelper(
              gateway: _FakeLocationGateway(),
            ),
            onPickPhotos: (_) async => <KosPhotoUpload>[
              KosPhotoUpload(
                fileName: 'kamar.png',
                bytes: Uint8List.fromList(const <int>[
                  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00,
                  0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01,
                  0x00, 0x00, 0x00, 0x01, 0x08, 0x06, 0x00, 0x00, 0x00, 0x1F,
                  0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
                  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00,
                  0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
                  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
                ]),
                contentType: 'image/png',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final submitButton = find.widgetWithText(FilledButton, 'Simpan Kos');
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Unggah minimal 1 foto kos.'), findsOneWidget);
    expect(find.text('Nama kos wajib diisi.'), findsOneWidget);

    await tester.ensureVisible(find.text('Pilih Foto'));
    await tester.tap(find.text('Pilih Foto'));
    await tester.pumpAndSettle();
    expect(find.text('Foto Kos (1/3)'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Kos'),
      'Kos Mawar Baru',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Alamat Lengkap'),
      'Jl. Udayana No. 20',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga / Bulan (Rp)'),
      '800000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Jarak Kampus (m)'),
      '350',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nomor WhatsApp Pemilik'),
      '6281234567890',
    );

    final gpsButton = find.text('Ambil Lokasi Saat Ini');
    await tester.ensureVisible(gpsButton);
    await tester.tap(gpsButton);
    await tester.pumpAndSettle();

    expect(find.text('-8.116500'), findsOneWidget);
    expect(find.text('115.088200'), findsOneWidget);

    ScaffoldMessenger.of(tester.element(submitButton)).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(crudRepo.items.length, 1);
    expect(crudRepo.items.first.name, 'Kos Mawar Baru');
    expect(crudRepo.items.first.monthlyPrice, 800000);
    expect(crudRepo.items.first.latitude, closeTo(-8.1165, 0.0001));
  });

  testWidgets('KosFormScreen mode edit mengubah data kos milik sendiri', (
    WidgetTester tester,
  ) async {
    final existing = _sampleKos().copyWith(
      photoUrls: const <String>[
        'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/foto1.jpg',
      ],
    );
    final crudRepo = _FakeCrudKosRepository(initialItems: <Kos>[existing]);
    final ownerProfile = UserProfile(
      id: 'owner-1',
      email: 'pemilik@example.com',
      role: UserRole.pemilikKos,
      createdAt: DateTime.utc(2026, 11, 27),
    );
    final authProvider = AuthProvider(
      repository: _FakeAuthRepository(initialProfile: ownerProfile),
    );
    await authProvider.restoreSession();

    final ownerKosProvider = OwnerKosProvider(repository: crudRepo);
    await ownerKosProvider.loadOwnerKos('owner-1');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<KosListProvider>(
            create: (_) => KosListProvider(repository: crudRepo),
          ),
          ChangeNotifierProvider<OwnerKosProvider>.value(
            value: ownerKosProvider,
          ),
        ],
        child: MaterialApp(
          home: KosFormScreen(existingKos: existing),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Kos'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Harga / Bulan (Rp)'),
      '950000',
    );

    final saveButton = find.widgetWithText(FilledButton, 'Simpan Perubahan');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    expect(crudRepo.items.first.monthlyPrice, 950000);
  });

  testWidgets(
      'OwnerKosListScreen menampilkan dialog konfirmasi hapus dan menghapus kos',
      (WidgetTester tester) async {
    final crudRepo = _FakeCrudKosRepository(initialItems: <Kos>[_sampleKos()]);
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(
          initialProfile: UserProfile(
            id: 'owner-1',
            email: 'pemilik@example.com',
            role: UserRole.pemilikKos,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ),
        kosRepository: crudRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kelola Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Kos Melati Kampus'), findsOneWidget);

    final deleteButton = find.text('Hapus');
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(deleteButton);
    await tester.pumpAndSettle();
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();

    expect(find.text('Hapus Kos?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(crudRepo.items, isEmpty);
    expect(find.text('Belum Ada Kos Didaftarkan'), findsOneWidget);
  });

  testWidgets(
      'Ubah cepat status Tersedia <-> Penuh tampil di OwnerKosListScreen, KosCard, dan KosDetailScreen',
      (WidgetTester tester) async {
    final crudRepo = _FakeCrudKosRepository(initialItems: <Kos>[_sampleKos()]);
    await tester.pumpWidget(
      KosFinderApp(
        config: _validConfig,
        authRepository: _FakeAuthRepository(
          initialProfile: UserProfile(
            id: 'owner-1',
            email: 'pemilik@example.com',
            role: UserRole.pemilikKos,
            createdAt: DateTime.utc(2026, 11, 27),
          ),
        ),
        kosRepository: crudRepo,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kelola Kos'));
    await tester.pumpAndSettle();

    expect(find.text('Tersedia'), findsOneWidget);
    expect(find.text('Tandai Penuh'), findsOneWidget);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tandai Penuh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tandai Penuh'));
    await tester.pumpAndSettle();

    expect(crudRepo.items.first.availabilityStatus, 'Penuh');
    expect(find.text('Penuh'), findsOneWidget);
    expect(find.text('Tandai Tersedia'), findsOneWidget);

    // Buka KosDetailScreen untuk memastikan status Penuh dan banner tampil
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kos Melati Kampus'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kos Melati Kampus'));
    await tester.pumpAndSettle();

    expect(find.text('Penuh'), findsOneWidget);
    expect(
      find.text('Saat ini kamar kos berstatus Penuh.'),
      findsOneWidget,
    );
  });
}
