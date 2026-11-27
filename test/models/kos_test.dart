import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/formatters.dart';
import 'package:kosfinder/models/kos.dart';

void main() {
  group('Kos model', () {
    test('mem-parsing JSON Supabase lengkap dengan harga dan jarak bertipe int',
        () {
      final json = <String, dynamic>{
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati Kampus',
        'address': 'Jl. Udayana No. 12',
        'distance_meters': 500,
        'monthly_price': 850000,
        'kos_type': 'Putri',
        'facilities': ['WiFi', 'AC', 'Kamar Mandi Dalam'],
        'availability_status': 'Tersedia',
        'whatsapp_number': '6281234567890',
        'latitude': -8.1165,
        'longitude': 115.0882,
        'photo_urls': [
          'https://example.supabase.co/storage/v1/object/public/kos-photos/owner-1/1.jpg',
        ],
        'created_at': '2026-11-27T08:00:00Z',
        'updated_at': '2026-11-27T09:00:00Z',
      };

      final kos = Kos.fromJson(json);

      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.name, 'Kos Melati Kampus');
      expect(kos.address, 'Jl. Udayana No. 12');
      expect(kos.distanceMeters, 500);
      expect(kos.monthlyPrice, 850000);
      expect(kos.monthlyPrice, isA<int>());
      expect(kos.kosType, 'Putri');
      expect(kos.facilities, ['WiFi', 'AC', 'Kamar Mandi Dalam']);
      expect(kos.availabilityStatus, 'Tersedia');
      expect(kos.isAvailable, isTrue);
      expect(kos.whatsappNumber, '6281234567890');
      expect(kos.latitude, -8.1165);
      expect(kos.longitude, 115.0882);
      expect(kos.hasCoordinates, isTrue);
      expect(kos.photoUrls.length, 1);
      expect(kos.primaryPhotoUrl, isNotNull);
    });

    test('menangani koordinat GPS opsional bernilai null dan status Penuh',
        () {
      final json = <String, dynamic>{
        'id': 'kos-2',
        'owner_id': 'owner-2',
        'name': 'Kos Putra Harmoni',
        'address': 'Jl. Ahmad Yani No. 5',
        'distance_meters': 1200,
        'monthly_price': 600000,
        'kos_type': 'Putra',
        'facilities': ['WiFi'],
        'availability_status': 'Penuh',
        'whatsapp_number': '6289876543210',
        'latitude': null,
        'longitude': null,
        'photo_urls': ['https://example.com/foto1.png'],
        'created_at': '2026-11-27T08:00:00Z',
      };

      final kos = Kos.fromJson(json);

      expect(kos.latitude, isNull);
      expect(kos.longitude, isNull);
      expect(kos.hasCoordinates, isFalse);
      expect(kos.isAvailable, isFalse);
      expect(kos.updatedAt, kos.createdAt);

      final roundTrip = Kos.fromJson(kos.toJson());
      expect(roundTrip.monthlyPrice, 600000);
      expect(roundTrip.toWriteJson().containsKey('id'), isFalse);
    });

    test('copyWith dapat menghapus koordinat dengan clearCoordinates', () {
      final kos = Kos(
        id: 'kos-3',
        ownerId: 'owner-3',
        name: 'Kos Campur',
        address: 'Jl. Kartini',
        distanceMeters: 300,
        monthlyPrice: 700000,
        kosType: 'Campur',
        facilities: const ['WiFi'],
        availabilityStatus: 'Tersedia',
        whatsappNumber: '628111222333',
        latitude: -8.11,
        longitude: 115.09,
        photoUrls: const ['https://example.com/a.jpg'],
        createdAt: DateTime.utc(2026, 11, 27),
        updatedAt: DateTime.utc(2026, 11, 27),
      );

      final updated = kos.copyWith(
        monthlyPrice: 750000,
        clearCoordinates: true,
      );

      expect(updated.monthlyPrice, 750000);
      expect(updated.latitude, isNull);
      expect(updated.longitude, isNull);
      expect(updated.hasCoordinates, isFalse);
    });
  });

  group('Formatters', () {
    test('formatRupiah dan formatMonthlyPrice memformat angka Rupiah', () {
      expect(formatRupiah(750000), 'Rp 750.000');
      expect(formatRupiah(1250000), 'Rp 1.250.000');
      expect(formatMonthlyPrice(850000), 'Rp 850.000 / bulan');
    });

    test('formatDistance menampilkan meter jika < 1000 m dan km jika >= 1000 m',
        () {
      expect(formatDistance(0), '0 m');
      expect(formatDistance(500), '500 m');
      expect(formatDistance(999), '999 m');
      expect(formatDistance(1000), '1.0 km');
      expect(formatDistance(1200), '1.2 km');
      expect(formatDistance(2500), '2.5 km');
      expect(formatDistance(2560), '2.6 km');
    });
  });
}
