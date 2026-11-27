import 'dart:async';

import 'package:geolocator/geolocator.dart';

/// Titik koordinat GPS hasil pengambilan lokasi perangkat.
class GpsCoordinates {
  const GpsCoordinates({
    required this.latitude,
    required this.longitude,
  });

  final double latitude;
  final double longitude;
}

/// Hasil pengambilan lokasi GPS yang aman untuk ditangani di UI.
class LocationFetchResult {
  const LocationFetchResult.success(this.coordinates) : errorMessage = null;

  const LocationFetchResult.failure(this.errorMessage) : coordinates = null;

  final GpsCoordinates? coordinates;
  final String? errorMessage;

  bool get isSuccess => coordinates != null;
}

/// Abstraksi pemanggilan layanan lokasi agar mudah diuji tanpa hardware GPS.
abstract class LocationGateway {
  Future<bool> isLocationServiceEnabled();

  Future<LocationPermission> checkPermission();

  Future<LocationPermission> requestPermission();

  Future<GpsCoordinates> getCurrentPosition();
}

/// Implementasi [LocationGateway] menggunakan package `geolocator`.
class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();

  @override
  Future<bool> isLocationServiceEnabled() {
    return Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<LocationPermission> checkPermission() {
    return Geolocator.checkPermission();
  }

  @override
  Future<LocationPermission> requestPermission() {
    return Geolocator.requestPermission();
  }

  @override
  Future<GpsCoordinates> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return GpsCoordinates(
      latitude: position.latitude,
      longitude: position.longitude,
    );
  }
}

/// Helper untuk mengambil koordinat GPS saat ini secara opsional.
class LocationHelper {
  const LocationHelper({LocationGateway? gateway})
      : _gateway = gateway ?? const GeolocatorGateway();

  final LocationGateway _gateway;

  Future<LocationFetchResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await _gateway.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationFetchResult.failure(
          'Layanan GPS nonaktif. Aktifkan lokasi atau isi koordinat secara manual.',
        );
      }

      var permission = await _gateway.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _gateway.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationFetchResult.failure(
          'Izin lokasi ditolak. Anda tetap dapat mengisi alamat dan koordinat secara manual.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationFetchResult.failure(
          'Izin lokasi ditolak permanen. Aktifkan di Pengaturan atau isi koordinat secara manual.',
        );
      }

      final coords = await _gateway.getCurrentPosition();
      return LocationFetchResult.success(coords);
    } on TimeoutException {
      return const LocationFetchResult.failure(
        'Sinyal GPS lemah atau timeout. Silakan coba lagi atau isi koordinat manual.',
      );
    } catch (_) {
      return const LocationFetchResult.failure(
        'Gagal mengambil lokasi GPS. Alamat dan koordinat tetap bisa diisi manual.',
      );
    }
  }
}
