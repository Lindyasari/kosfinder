import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosRepository implements KosRepository {
  _FakeKosRepository({required this.onFetch});

  final Future<List<Kos>> Function() onFetch;

  @override
  Future<List<Kos>> fetchKosList() => onFetch();
}

Kos _sampleKos({required String id, required String name}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: name,
    address: 'Jl. Kampus No. 1',
    distanceMeters: 400,
    monthlyPrice: 800000,
    kosType: 'Putri',
    facilities: const ['WiFi', 'AC'],
    availabilityStatus: 'Tersedia',
    whatsappNumber: '6281234567890',
    photoUrls: const ['https://example.com/foto.jpg'],
    createdAt: DateTime.utc(2026, 11, 27),
    updatedAt: DateTime.utc(2026, 11, 27),
  );
}

void main() {
  group('KosListProvider', () {
    test('state awal sebelum loadKosList dipanggil', () {
      final provider = KosListProvider(
        repository: _FakeKosRepository(onFetch: () async => const <Kos>[]),
      );

      expect(provider.items, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isFalse);
      expect(provider.isEmpty, isFalse);
      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('berhasil memuat daftar kos dan mengatur status loading', () async {
      final loadingStates = <bool>[];
      final provider = KosListProvider(
        repository: _FakeKosRepository(
          onFetch: () async => <Kos>[
            _sampleKos(id: '1', name: 'Kos Anggrek'),
            _sampleKos(id: '2', name: 'Kos Mawar'),
          ],
        ),
      );

      provider.addListener(() {
        loadingStates.add(provider.isLoading);
      });

      await provider.loadKosList();

      expect(loadingStates, [true, false]);
      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.isEmpty, isFalse);
      expect(provider.hasError, isFalse);
      expect(provider.items.length, 2);
      expect(provider.items.first.name, 'Kos Anggrek');
    });

    test('menandai isEmpty true ketika data kos dari backend kosong', () async {
      final provider = KosListProvider(
        repository: _FakeKosRepository(onFetch: () async => const <Kos>[]),
      );

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.isEmpty, isTrue);
      expect(provider.hasError, isFalse);
      expect(provider.items, isEmpty);
    });

    test('menangani SocketException saat koneksi gagal tanpa crash', () async {
      final provider = KosListProvider(
        repository: _FakeKosRepository(
          onFetch: () async => throw const SocketException('No internet'),
        ),
      );

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.isEmpty, isFalse);
      expect(provider.errorMessage, contains('koneksi internet'));
    });

    test('menangani TimeoutException dan PostgrestException dengan pesan jelas',
        () async {
      final timeoutProvider = KosListProvider(
        repository: _FakeKosRepository(
          onFetch: () async => throw TimeoutException('Timeout'),
        ),
      );
      await timeoutProvider.loadKosList();
      expect(timeoutProvider.hasError, isTrue);
      expect(timeoutProvider.errorMessage, contains('koneksi internet'));

      final serverProvider = KosListProvider(
        repository: _FakeKosRepository(
          onFetch: () async => throw const PostgrestException(message: 'DB error'),
        ),
      );
      await serverProvider.loadKosList();
      expect(serverProvider.hasError, isTrue);
      expect(serverProvider.errorMessage, contains('server'));
    });

    test('membersihkan errorMessage ketika coba lagi berhasil', () async {
      var attempt = 0;
      final provider = KosListProvider(
        repository: _FakeKosRepository(
          onFetch: () async {
            attempt++;
            if (attempt == 1) {
              throw const SocketException('Offline');
            }
            return <Kos>[_sampleKos(id: '1', name: 'Kos Cendana')];
          },
        ),
      );

      await provider.loadKosList();
      expect(provider.hasError, isTrue);

      await provider.loadKosList();
      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.items.length, 1);
      expect(provider.items.first.name, 'Kos Cendana');
    });

    test('menghentikan loading dan menampilkan error saat request timeout (hang)',
        () async {
      final hangingCompleter = Completer<List<Kos>>();
      final provider = KosListProvider(
        repository: _FakeKosRepository(onFetch: () => hangingCompleter.future),
        requestTimeout: const Duration(milliseconds: 50),
      );

      await provider.loadKosList();

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, contains('koneksi internet'));
    });
  });
}
