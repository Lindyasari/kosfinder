import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/kos_validators.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeOwnerKosRepository implements OwnerKosRepository {
  _FakeOwnerKosRepository({
    List<Kos>? initialItems,
    this.createError,
    this.updateError,
  }) : _store = List<Kos>.from(initialItems ?? const <Kos>[]);

  final List<Kos> _store;
  final Object? createError;
  final Object? updateError;

  final List<String> uploadedPaths = <String>[];
  final List<String> deletedPhotoUrls = <String>[];
  int _counter = 0;

  @override
  Future<List<Kos>> fetchKosList() async => List<Kos>.from(_store);

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    return _store.where((kos) => kos.ownerId == ownerId).toList();
  }

  @override
  Future<String> uploadKosPhoto({
    required String ownerId,
    required KosPhotoUpload photo,
  }) async {
    _counter++;
    final path = '$ownerId/${_counter}_${photo.fileName}';
    uploadedPaths.add(path);
    return 'https://example.supabase.co/storage/v1/object/public/kos-photos/$path';
  }

  @override
  Future<void> deleteKosPhotoByUrl(String publicUrl) async {
    deletedPhotoUrls.add(publicUrl);
  }

  @override
  Future<Kos> createKos(Kos kos) async {
    if (createError != null) {
      throw createError!;
    }
    _counter++;
    final created = kos.copyWith(id: 'kos-created-$_counter');
    _store.insert(0, created);
    return created;
  }

  @override
  Future<Kos> updateKos(Kos kos) async {
    if (updateError != null) {
      throw updateError!;
    }
    final index = _store.indexWhere(
      (item) => item.id == kos.id && item.ownerId == kos.ownerId,
    );
    if (index == -1) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin mengubah kos ini.',
      );
    }
    _store[index] = kos;
    return kos;
  }

  @override
  Future<Kos> updateAvailabilityStatus({
    required String kosId,
    required String ownerId,
    required String status,
  }) async {
    if (updateError != null) {
      throw updateError!;
    }
    final index = _store.indexWhere(
      (item) => item.id == kosId && item.ownerId == ownerId,
    );
    if (index == -1) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin mengubah status kos ini.',
      );
    }
    final updated = _store[index].copyWith(availabilityStatus: status);
    _store[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
    final before = _store.length;
    _store.removeWhere((item) => item.id == kosId && item.ownerId == ownerId);
    if (_store.length == before) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin menghapus kos ini.',
      );
    }
  }
}

KosPhotoUpload _samplePhoto({
  String fileName = 'kamar.jpg',
  int sizeBytes = 1024,
  String contentType = 'image/jpeg',
}) {
  return KosPhotoUpload(
    fileName: fileName,
    bytes: Uint8List(sizeBytes),
    contentType: contentType,
  );
}

Kos _sampleKos({
  String id = 'kos-1',
  String ownerId = 'owner-1',
  List<String> photoUrls = const <String>[
    'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/foto1.jpg',
    'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/foto2.png',
  ],
}) {
  return Kos(
    id: id,
    ownerId: ownerId,
    name: 'Kos Melati',
    address: 'Jl. Udayana No. 12',
    distanceMeters: 500,
    monthlyPrice: 850000,
    kosType: 'Putri',
    facilities: const <String>['WiFi', 'AC'],
    availabilityStatus: 'Tersedia',
    whatsappNumber: '6281234567890',
    photoUrls: photoUrls,
    createdAt: DateTime.utc(2026, 11, 27),
    updatedAt: DateTime.utc(2026, 11, 27),
  );
}

void main() {
  group('extractKosPhotoStoragePath', () {
    test('mengekstrak path object di bucket kos-photos dari public URL', () {
      const url =
          'https://contoh.supabase.co/storage/v1/object/public/kos-photos/owner-1/123_foto%20kamar.jpg';
      expect(
        extractKosPhotoStoragePath(url),
        'owner-1/123_foto kamar.jpg',
      );
      expect(
        extractKosPhotoStoragePath('https://example.com/external.jpg'),
        isNull,
      );
    });
  });

  group('OwnerKosProvider CRUD & Validasi', () {
    test('createKos menolak 0 foto, >3 foto, ukuran >2 MB, dan format WA salah',
        () async {
      final repo = _FakeOwnerKosRepository();
      final provider = OwnerKosProvider(repository: repo);

      // 0 foto
      final noPhoto = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos A',
        address: 'Jl. A',
        distanceMeters: 200,
        monthlyPrice: 700000,
        kosType: 'Putra',
        facilities: const ['WiFi'],
        whatsappNumber: '6281234567890',
        newPhotos: const <KosPhotoUpload>[],
      );
      expect(noPhoto, isNull);
      expect(provider.submitError, contains('minimal 1'));

      // > 3 foto
      final tooManyPhotos = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos A',
        address: 'Jl. A',
        distanceMeters: 200,
        monthlyPrice: 700000,
        kosType: 'Putra',
        facilities: const ['WiFi'],
        whatsappNumber: '6281234567890',
        newPhotos: List<KosPhotoUpload>.generate(
          4,
          (i) => _samplePhoto(fileName: 'f$i.jpg'),
        ),
      );
      expect(tooManyPhotos, isNull);
      expect(provider.submitError, contains('Maksimal 3'));

      // Ukuran > 2 MB
      final oversized = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos A',
        address: 'Jl. A',
        distanceMeters: 200,
        monthlyPrice: 700000,
        kosType: 'Putra',
        facilities: const ['WiFi'],
        whatsappNumber: '6281234567890',
        newPhotos: <KosPhotoUpload>[
          _samplePhoto(sizeBytes: maxPhotoSizeBytes + 1),
        ],
      );
      expect(oversized, isNull);
      expect(provider.submitError, contains('2 MB'));

      // Nomor WA salah
      final invalidWa = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos A',
        address: 'Jl. A',
        distanceMeters: 200,
        monthlyPrice: 700000,
        kosType: 'Putra',
        facilities: const ['WiFi'],
        whatsappNumber: '081234567890',
        newPhotos: <KosPhotoUpload>[_samplePhoto()],
      );
      expect(invalidWa, isNull);
      expect(provider.submitError, contains('diawali 62'));
      expect(repo.uploadedPaths, isEmpty);
    });

    test('createKos mengunggah 1-3 foto ke <owner_id>/... dan menambah ke items',
        () async {
      final repo = _FakeOwnerKosRepository();
      final provider = OwnerKosProvider(repository: repo);

      final created = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos Harmoni',
        address: 'Jl. Kampus No. 3',
        distanceMeters: 350,
        monthlyPrice: 900000,
        kosType: 'Campur',
        facilities: const ['WiFi', 'AC'],
        whatsappNumber: '6281234567890',
        latitude: -8.1165,
        longitude: 115.0882,
        newPhotos: <KosPhotoUpload>[
          _samplePhoto(fileName: 'depan.jpg'),
          _samplePhoto(fileName: 'kamar.png', contentType: 'image/png'),
        ],
      );

      expect(created, isNotNull);
      expect(repo.uploadedPaths.length, 2);
      expect(repo.uploadedPaths.first, startsWith('owner-1/'));
      expect(provider.items.length, 1);
      expect(provider.items.first.name, 'Kos Harmoni');
      expect(provider.items.first.monthlyPrice, 900000);
      expect(provider.submitError, isNull);
    });

    test('createKos membersihkan foto jika simpan ke database gagal', () async {
      final repo = _FakeOwnerKosRepository(
        createError: const SocketException('Offline'),
      );
      final provider = OwnerKosProvider(repository: repo);

      final created = await provider.createKos(
        ownerId: 'owner-1',
        name: 'Kos Gagal',
        address: 'Jl. Kampus',
        distanceMeters: 400,
        monthlyPrice: 700000,
        kosType: 'Putra',
        facilities: const ['WiFi'],
        whatsappNumber: '6281234567890',
        newPhotos: <KosPhotoUpload>[_samplePhoto(fileName: 'depan.jpg')],
      );

      expect(created, isNull);
      expect(repo.uploadedPaths.length, 1);
      expect(repo.deletedPhotoUrls.length, 1);
      expect(provider.submitError, contains('koneksi internet'));
    });

    test('updateKos menyinkronkan foto lama & baru (1-3 foto) dan update state',
        () async {
      final existing = _sampleKos();
      final repo = _FakeOwnerKosRepository(initialItems: <Kos>[existing]);
      final provider = OwnerKosProvider(repository: repo);
      await provider.loadOwnerKos('owner-1');

      final updated = await provider.updateKos(
        existingKos: existing,
        ownerId: 'owner-1',
        name: 'Kos Melati Baru',
        address: 'Jl. Udayana No. 12A',
        distanceMeters: 450,
        monthlyPrice: 950000,
        kosType: 'Putri',
        facilities: const ['WiFi', 'AC', 'Kamar Mandi Dalam'],
        availabilityStatus: 'Penuh',
        whatsappNumber: '6281234567890',
        keptPhotoUrls: <String>[existing.photoUrls.first],
        newPhotos: <KosPhotoUpload>[_samplePhoto(fileName: 'baru.png')],
      );

      expect(updated, isNotNull);
      expect(provider.items.first.name, 'Kos Melati Baru');
      expect(provider.items.first.monthlyPrice, 950000);
      expect(provider.items.first.availabilityStatus, 'Penuh');
      expect(provider.items.first.photoUrls.length, 2);
      expect(repo.deletedPhotoUrls, [existing.photoUrls[1]]);
    });

    test('deleteKos menghapus item dan membersihkan foto di storage', () async {
      final existing = _sampleKos();
      final repo = _FakeOwnerKosRepository(initialItems: <Kos>[existing]);
      final provider = OwnerKosProvider(repository: repo);
      await provider.loadOwnerKos('owner-1');

      final ok = await provider.deleteKos(kos: existing, ownerId: 'owner-1');

      expect(ok, isTrue);
      expect(provider.items, isEmpty);
      expect(repo.deletedPhotoUrls, existing.photoUrls);
    });

    test('menolak ubah/hapus kos milik pemilik lain dan menangani error RLS 42501',
        () async {
      final kosMilikA = _sampleKos(id: 'kos-A', ownerId: 'owner-A');
      final repo = _FakeOwnerKosRepository(
        initialItems: <Kos>[kosMilikA],
        updateError: const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      );
      final provider = OwnerKosProvider(repository: repo);
      await provider.loadOwnerKos('owner-A');

      // Pemilik B mencoba hapus kos milik A
      final deleteBlocked = await provider.deleteKos(
        kos: kosMilikA,
        ownerId: 'owner-B',
      );
      expect(deleteBlocked, isFalse);
      expect(provider.submitError, contains('tidak memiliki izin'));
      expect(provider.items.length, 1);

      // Penolakan RLS backend (kode 42501) saat update
      final rlsBlocked = await provider.updateKos(
        existingKos: kosMilikA,
        ownerId: 'owner-A',
        name: 'Kos Melati',
        address: 'Jl. Udayana',
        distanceMeters: 500,
        monthlyPrice: 850000,
        kosType: 'Putri',
        facilities: const ['WiFi'],
        availabilityStatus: 'Tersedia',
        whatsappNumber: '6281234567890',
        keptPhotoUrls: kosMilikA.photoUrls,
      );
      expect(rlsBlocked, isNull);
      expect(provider.submitError, contains('RLS'));
    });

    test('toggleAvailabilityStatus mengubah Tersedia <-> Penuh dan menolak non-pemilik',
        () async {
      final existing = _sampleKos(id: 'kos-toggle', ownerId: 'owner-1');
      final repo = _FakeOwnerKosRepository(initialItems: <Kos>[existing]);
      final provider = OwnerKosProvider(repository: repo);
      await provider.loadOwnerKos('owner-1');

      final toPenuh = await provider.toggleAvailabilityStatus(
        kos: provider.items.first,
        ownerId: 'owner-1',
      );
      expect(toPenuh?.availabilityStatus, 'Penuh');
      expect(provider.items.first.isAvailable, isFalse);

      final toTersedia = await provider.toggleAvailabilityStatus(
        kos: provider.items.first,
        ownerId: 'owner-1',
      );
      expect(toTersedia?.availabilityStatus, 'Tersedia');
      expect(provider.items.first.isAvailable, isTrue);

      final blocked = await provider.toggleAvailabilityStatus(
        kos: provider.items.first,
        ownerId: 'owner-lain',
      );
      expect(blocked, isNull);
      expect(provider.submitError, contains('tidak memiliki izin'));
    });

    test('loadOwnerKos berhenti loading dan menetapkan error saat request hang',
        () async {
      final provider = OwnerKosProvider(
        repository: _HangingOwnerKosRepository(),
        requestTimeout: const Duration(milliseconds: 50),
      );

      await provider.loadOwnerKos('owner-1');

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, contains('koneksi internet'));
    });
  });
}

class _HangingOwnerKosRepository implements KosRepository {
  @override
  Future<List<Kos>> fetchKosList() => Completer<List<Kos>>().future;
}
