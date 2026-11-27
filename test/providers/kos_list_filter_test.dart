import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeSearchKosRepository implements KosSearchRepository {
  _FakeSearchKosRepository(this._data);

  final List<Kos> _data;
  KosFilter? lastFilter;

  @override
  Future<List<Kos>> fetchKosList() => searchKos(const KosFilter());

  @override
  Future<List<Kos>> searchKos(KosFilter filter) async {
    lastFilter = filter;
    return applyKosFilter(_data, filter);
  }
}

Kos _buildKos({
  required String id,
  required String name,
  required String address,
  required int monthlyPrice,
  required String kosType,
  required List<String> facilities,
  required DateTime createdAt,
}) {
  return Kos(
    id: id,
    ownerId: 'owner-1',
    name: name,
    address: address,
    distanceMeters: 450,
    monthlyPrice: monthlyPrice,
    kosType: kosType,
    facilities: facilities,
    availabilityStatus: 'Tersedia',
    whatsappNumber: '6281234567890',
    photoUrls: const ['https://example.com/foto.jpg'],
    createdAt: createdAt,
    updatedAt: createdAt,
  );
}

List<Kos> _sampleDataset() {
  return <Kos>[
    _buildKos(
      id: '1',
      name: 'Kos Melati Indah',
      address: 'Jl. Udayana No. 10',
      monthlyPrice: 900000,
      kosType: 'Putri',
      facilities: const ['WiFi', 'AC', 'Kamar Mandi Dalam'],
      createdAt: DateTime.utc(2026, 11, 25),
    ),
    _buildKos(
      id: '2',
      name: 'Kos Putra Mandiri',
      address: 'Jl. Ahmad Yani No. 22',
      monthlyPrice: 600000,
      kosType: 'Putra',
      facilities: const ['WiFi'],
      createdAt: DateTime.utc(2026, 11, 27),
    ),
    _buildKos(
      id: '3',
      name: 'Kos Harmoni Kampus',
      address: 'Jl. Udayana Gang 2',
      monthlyPrice: 750000,
      kosType: 'Campur',
      facilities: const ['WiFi', 'Kamar Mandi Dalam'],
      createdAt: DateTime.utc(2026, 11, 26),
    ),
  ];
}

void main() {
  group('Pencarian, Filter, dan Sorting Kos', () {
    test('mencari kata kunci pada nama kos dan alamat secara case-insensitive',
        () async {
      final repo = _FakeSearchKosRepository(_sampleDataset());
      final provider = KosListProvider(repository: repo);

      await provider.setKeyword('udayana');

      expect(provider.hasActiveFilter, isTrue);
      expect(provider.items.map((e) => e.id).toList(), ['3', '1']);

      await provider.setKeyword('Mandiri');
      expect(provider.items.map((e) => e.id).toList(), ['2']);
    });

    test('memfilter berdasarkan tipe kos, rentang harga, dan fasilitas dasar',
        () async {
      final repo = _FakeSearchKosRepository(_sampleDataset());
      final provider = KosListProvider(repository: repo);

      await provider.applyFilter(
        const KosFilter(
          kosType: 'Putri',
          minPrice: 700000,
          maxPrice: 1000000,
          facilities: <String>['WiFi', 'AC'],
        ),
      );

      expect(repo.lastFilter?.kosType, 'Putri');
      expect(provider.items.length, 1);
      expect(provider.items.first.id, '1');
    });

    test('mengurutkan berdasarkan harga termurah dan terbaru', () async {
      final repo = _FakeSearchKosRepository(_sampleDataset());
      final provider = KosListProvider(repository: repo);

      await provider.applyFilter(
        const KosFilter(sortBy: KosSortOption.cheapest),
      );
      expect(
        provider.items.map((e) => e.monthlyPrice).toList(),
        [600000, 750000, 900000],
      );

      await provider.applyFilter(
        const KosFilter(sortBy: KosSortOption.newest),
      );
      expect(provider.items.map((e) => e.id).toList(), ['2', '3', '1']);
    });

    test('menandai isEmpty true saat filter tidak menghasilkan kecocokan',
        () async {
      final repo = _FakeSearchKosRepository(_sampleDataset());
      final provider = KosListProvider(repository: repo);

      await provider.applyFilter(
        const KosFilter(
          keyword: 'tidak-ada',
          minPrice: 2000000,
        ),
      );

      expect(provider.items, isEmpty);
      expect(provider.isEmpty, isTrue);
      expect(provider.hasError, isFalse);
      expect(provider.hasActiveFilter, isTrue);
    });

    test('resetFilters mengembalikan seluruh daftar kos dan filter bawaan',
        () async {
      final repo = _FakeSearchKosRepository(_sampleDataset());
      final provider = KosListProvider(repository: repo);

      await provider.applyFilter(
        const KosFilter(
          kosType: 'Putra',
          sortBy: KosSortOption.cheapest,
        ),
      );
      expect(provider.items.length, 1);
      expect(provider.hasActiveFilter, isTrue);

      await provider.resetFilters();

      expect(provider.hasActiveFilter, isFalse);
      expect(provider.filter.sortBy, KosSortOption.newest);
      expect(provider.items.length, 3);
      expect(provider.items.map((e) => e.id).toList(), ['2', '3', '1']);
    });
  });
}
