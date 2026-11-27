import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:kosfinder/core/kos_validators.dart';
import 'package:kosfinder/core/location_helper.dart';

class _FakeLocationGateway implements LocationGateway {
  const _FakeLocationGateway({
    this.serviceEnabled = true,
    this.initialPermission = LocationPermission.whileInUse,
    this.requestedPermission = LocationPermission.whileInUse,
    this.position,
    this.error,
  });

  final bool serviceEnabled;
  final LocationPermission initialPermission;
  final LocationPermission requestedPermission;
  final GpsCoordinates? position;
  final Object? error;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => initialPermission;

  @override
  Future<LocationPermission> requestPermission() async => requestedPermission;

  @override
  Future<GpsCoordinates> getCurrentPosition() async {
    if (error != null) {
      throw error!;
    }
    return position!;
  }
}

void main() {
  group('Kos validators', () {
    test('validateRequiredText menolak kosong atau spasi saja', () {
      expect(validateRequiredText('', fieldName: 'Nama kos'), isNotNull);
      expect(validateRequiredText('   ', fieldName: 'Nama kos'), isNotNull);
      expect(validateRequiredText('Kos Melati', fieldName: 'Nama kos'), isNull);
    });

    test('validateMonthlyPrice dan validateDistanceMeters validasi angka', () {
      expect(validateMonthlyPrice('850000'), isNull);
      expect(validateMonthlyPrice('0'), isNotNull);
      expect(validateMonthlyPrice('-100'), isNotNull);
      expect(validateMonthlyPrice('abc'), isNotNull);

      expect(validateDistanceMeters('0'), isNull);
      expect(validateDistanceMeters('500'), isNull);
      expect(validateDistanceMeters('-1'), isNotNull);
      expect(validateDistanceMeters('jauh'), isNotNull);
    });

    test('validateWhatsappNumber menerima 62... dan menolak +62 / 08 / pendek',
        () {
      expect(validateWhatsappNumber('6281234567890'), isNull);
      expect(validateWhatsappNumber('+6281234567890'), contains('tanda +'));
      expect(validateWhatsappNumber('081234567890'), contains('diawali 62'));
      expect(validateWhatsappNumber('62812'), isNotNull);
      expect(validateWhatsappNumber(''), isNotNull);
    });

    test('validateOptionalCoordinates boleh kosong atau pasangan valid', () {
      expect(validateOptionalCoordinates('', ''), isNull);
      expect(validateOptionalCoordinates(null, null), isNull);
      expect(validateOptionalCoordinates('-8.1165', '115.0882'), isNull);

      expect(validateOptionalCoordinates('-8.1165', ''), isNotNull);
      expect(validateOptionalCoordinates('', '115.0882'), isNotNull);
      expect(validateOptionalCoordinates('95', '115.0882'), isNotNull);
      expect(validateOptionalCoordinates('-8.1165', '200'), isNotNull);
    });

    test('validatePhotoCount wajib minimal 1 dan maksimal 3 foto', () {
      expect(validatePhotoCount(0), isNotNull);
      expect(validatePhotoCount(1), isNull);
      expect(validatePhotoCount(2), isNull);
      expect(validatePhotoCount(3), isNull);
      expect(validatePhotoCount(4), isNotNull);
    });

    test('validatePhotoFile hanya menerima JPG/PNG maksimal 2 MB', () {
      expect(
        validatePhotoFile(fileName: 'kamar.jpg', sizeBytes: 1024 * 1024),
        isNull,
      );
      expect(
        validatePhotoFile(fileName: 'KAMAR.PNG', sizeBytes: maxPhotoSizeBytes),
        isNull,
      );
      expect(
        validatePhotoFile(fileName: 'kamar.jpeg', sizeBytes: 500000),
        isNull,
      );

      expect(
        validatePhotoFile(fileName: 'kamar.webp', sizeBytes: 500000),
        contains('JPG atau PNG'),
      );
      expect(
        validatePhotoFile(
          fileName: 'kamar.jpg',
          sizeBytes: maxPhotoSizeBytes + 1,
        ),
        contains('2 MB'),
      );
      expect(
        validatePhotoFile(fileName: 'kamar.png', sizeBytes: 0),
        isNotNull,
      );
    });
  });

  group('LocationHelper', () {
    test('mengembalikan koordinat saat GPS aktif dan izin diberikan',
        () async {
      const helper = LocationHelper(
        gateway: _FakeLocationGateway(
          initialPermission: LocationPermission.denied,
          requestedPermission: LocationPermission.whileInUse,
          position: GpsCoordinates(latitude: -8.1165, longitude: 115.0882),
        ),
      );

      final result = await helper.getCurrentLocation();

      expect(result.isSuccess, isTrue);
      expect(result.coordinates?.latitude, -8.1165);
      expect(result.coordinates?.longitude, 115.0882);
      expect(result.errorMessage, isNull);
    });

    test('mengembalikan pesan fallback manual saat GPS nonaktif atau ditolak',
        () async {
      const disabledHelper = LocationHelper(
        gateway: _FakeLocationGateway(serviceEnabled: false),
      );
      final disabledResult = await disabledHelper.getCurrentLocation();
      expect(disabledResult.isSuccess, isFalse);
      expect(disabledResult.errorMessage, contains('manual'));

      const deniedHelper = LocationHelper(
        gateway: _FakeLocationGateway(
          initialPermission: LocationPermission.denied,
          requestedPermission: LocationPermission.denied,
        ),
      );
      final deniedResult = await deniedHelper.getCurrentLocation();
      expect(deniedResult.isSuccess, isFalse);
      expect(deniedResult.errorMessage, contains('ditolak'));

      const foreverHelper = LocationHelper(
        gateway: _FakeLocationGateway(
          initialPermission: LocationPermission.deniedForever,
        ),
      );
      final foreverResult = await foreverHelper.getCurrentLocation();
      expect(foreverResult.isSuccess, isFalse);
      expect(foreverResult.errorMessage, contains('permanen'));

      final timeoutHelper = LocationHelper(
        gateway: _FakeLocationGateway(
          error: TimeoutException('GPS timeout'),
        ),
      );
      final timeoutResult = await timeoutHelper.getCurrentLocation();
      expect(timeoutResult.isSuccess, isFalse);
      expect(timeoutResult.errorMessage, contains('timeout'));
    });
  });
}
