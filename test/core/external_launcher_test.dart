import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/external_launcher.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_detail_provider.dart';

class _FakeExternalLauncher implements ExternalLauncher {
  _FakeExternalLauncher({required this.result, this.shouldThrow = false});

  final bool result;
  final bool shouldThrow;
  Uri? lastLaunchedUri;

  @override
  Future<bool> launchExternalUrl(Uri uri) async {
    lastLaunchedUri = uri;
    if (shouldThrow) {
      throw Exception('Launch failed');
    }
    return result;
  }
}

Kos _sampleKos({double? latitude, double? longitude}) {
  return Kos(
    id: 'kos-1',
    ownerId: 'owner-1',
    name: 'Kos Melati Kampus',
    address: 'Jl. Udayana No. 12, Singaraja',
    distanceMeters: 500,
    monthlyPrice: 850000,
    kosType: 'Putri',
    facilities: const ['WiFi', 'AC'],
    availabilityStatus: 'Tersedia',
    whatsappNumber: '6281234567890',
    latitude: latitude,
    longitude: longitude,
    photoUrls: const ['https://example.com/foto1.jpg'],
    createdAt: DateTime.utc(2026, 11, 27),
    updatedAt: DateTime.utc(2026, 11, 27),
  );
}

void main() {
  group('External launcher URL builders', () {
    test('buildGoogleMapsUri memakai koordinat GPS jika tersedia', () {
      final kos = _sampleKos(latitude: -8.1165, longitude: 115.0882);

      final uri = buildGoogleMapsUri(kos);

      expect(uri.scheme, 'https');
      expect(uri.host, 'www.google.com');
      expect(uri.path, '/maps/search/');
      expect(uri.queryParameters['api'], '1');
      expect(uri.queryParameters['query'], '-8.1165,115.0882');
    });

    test('buildGoogleMapsUri fallback ke alamat teks jika GPS kosong', () {
      final kos = _sampleKos();

      final uri = buildGoogleMapsUri(kos);

      expect(uri.queryParameters['query'], 'Jl. Udayana No. 12, Singaraja');
    });

    test('buildWhatsAppUri memuat nomor 62 dan pesan otomatis berisi nama kos',
        () {
      final kos = _sampleKos();

      final uri = buildWhatsAppUri(kos);

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], contains('Kos Melati Kampus'));
    });
  });

  group('KosDetailProvider', () {
    test('openGoogleMaps dan openWhatsApp sukses memanggil launcher', () async {
      final launcher = _FakeExternalLauncher(result: true);
      final provider = KosDetailProvider(
        kos: _sampleKos(latitude: -8.1165, longitude: 115.0882),
        launcher: launcher,
      );

      final mapsOk = await provider.openGoogleMaps();
      expect(mapsOk, isTrue);
      expect(launcher.lastLaunchedUri?.host, 'www.google.com');
      expect(provider.actionError, isNull);

      final waOk = await provider.openWhatsApp();
      expect(waOk, isTrue);
      expect(launcher.lastLaunchedUri?.host, 'wa.me');
      expect(provider.actionError, isNull);
    });

    test('menetapkan actionError tanpa crash saat peluncuran gagal', () async {
      final launcher = _FakeExternalLauncher(result: false);
      final provider = KosDetailProvider(
        kos: _sampleKos(),
        launcher: launcher,
      );

      final waOk = await provider.openWhatsApp();
      expect(waOk, isFalse);
      expect(provider.actionError, contains('WhatsApp'));

      provider.clearActionError();
      expect(provider.actionError, isNull);

      final throwingLauncher = _FakeExternalLauncher(
        result: false,
        shouldThrow: true,
      );
      final throwingProvider = KosDetailProvider(
        kos: _sampleKos(),
        launcher: throwingLauncher,
      );
      final mapsOk = await throwingProvider.openGoogleMaps();
      expect(mapsOk, isFalse);
      expect(throwingProvider.actionError, contains('Google Maps'));
    });
  });
}
