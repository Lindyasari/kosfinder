import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Nama bucket Supabase Storage untuk foto listing kos.
const String kosPhotosBucket = 'kos-photos';

/// Pengecualian ketika operasi tulis/hapus kos ditolak karena kepemilikan/RLS.
class KosPermissionException implements Exception {
  const KosPermissionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Data biner foto lokal yang siap diunggah ke Supabase Storage.
class KosPhotoUpload {
  const KosPhotoUpload({
    required this.fileName,
    required this.bytes,
    required this.contentType,
  });

  final String fileName;
  final Uint8List bytes;
  final String contentType;
}

/// Mengekstrak object path di bucket `kos-photos` dari public URL Supabase.
String? extractKosPhotoStoragePath(String publicUrl) {
  final uri = Uri.tryParse(publicUrl);
  if (uri == null) {
    return null;
  }
  const marker = '/object/public/$kosPhotosBucket/';
  final index = uri.path.indexOf(marker);
  if (index == -1) {
    return null;
  }
  final rawPath = uri.path.substring(index + marker.length);
  if (rawPath.isEmpty) {
    return null;
  }
  return Uri.decodeComponent(rawPath);
}

/// Pilihan pengurutan daftar kos di beranda.
enum KosSortOption {
  newest,
  cheapest,
}

/// Kriteria pencarian, filter, dan pengurutan daftar kos.
class KosFilter {
  const KosFilter({
    this.keyword = '',
    this.kosType,
    this.minPrice,
    this.maxPrice,
    this.facilities = const <String>[],
    this.sortBy = KosSortOption.newest,
  });

  final String keyword;
  final String? kosType;
  final int? minPrice;
  final int? maxPrice;
  final List<String> facilities;
  final KosSortOption sortBy;

  bool get hasActiveFilter =>
      keyword.trim().isNotEmpty ||
      kosType != null ||
      minPrice != null ||
      maxPrice != null ||
      facilities.isNotEmpty ||
      sortBy != KosSortOption.newest;

  KosFilter copyWith({
    String? keyword,
    String? kosType,
    bool clearKosType = false,
    int? minPrice,
    bool clearMinPrice = false,
    int? maxPrice,
    bool clearMaxPrice = false,
    List<String>? facilities,
    KosSortOption? sortBy,
  }) {
    return KosFilter(
      keyword: keyword ?? this.keyword,
      kosType: clearKosType ? null : (kosType ?? this.kosType),
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      facilities: facilities != null
          ? List<String>.unmodifiable(facilities)
          : this.facilities,
      sortBy: sortBy ?? this.sortBy,
    );
  }
}

/// Menerapkan pencarian, filter, dan pengurutan pada daftar [Kos] di memori.
List<Kos> applyKosFilter(List<Kos> items, KosFilter filter) {
  final normalizedKeyword = filter.keyword.trim().toLowerCase();

  final filtered = items.where((kos) {
    if (normalizedKeyword.isNotEmpty) {
      final matchesName = kos.name.toLowerCase().contains(normalizedKeyword);
      final matchesAddress =
          kos.address.toLowerCase().contains(normalizedKeyword);
      if (!matchesName && !matchesAddress) {
        return false;
      }
    }

    if (filter.kosType != null && kos.kosType != filter.kosType) {
      return false;
    }

    if (filter.minPrice != null && kos.monthlyPrice < filter.minPrice!) {
      return false;
    }

    if (filter.maxPrice != null && kos.monthlyPrice > filter.maxPrice!) {
      return false;
    }

    if (filter.facilities.isNotEmpty) {
      final kosFacilitiesLower =
          kos.facilities.map((e) => e.toLowerCase()).toSet();
      final hasAllFacilities = filter.facilities.every(
        (requiredFacility) =>
            kosFacilitiesLower.contains(requiredFacility.toLowerCase()),
      );
      if (!hasAllFacilities) {
        return false;
      }
    }

    return true;
  }).toList();

  filtered.sort((a, b) {
    switch (filter.sortBy) {
      case KosSortOption.cheapest:
        final priceCompare = a.monthlyPrice.compareTo(b.monthlyPrice);
        if (priceCompare != 0) {
          return priceCompare;
        }
        return b.createdAt.compareTo(a.createdAt);
      case KosSortOption.newest:
        return b.createdAt.compareTo(a.createdAt);
    }
  });

  return filtered;
}

/// Kontrak akses data kos dari sumber backend.
abstract class KosRepository {
  /// Mengambil daftar kos publik awal diurutkan dari yang terbaru.
  Future<List<Kos>> fetchKosList();
}

/// Kontrak tambahan untuk repository yang mendukung pencarian & filter di server.
abstract class KosSearchRepository implements KosRepository {
  /// Mengambil daftar kos berdasarkan [filter] pencarian, filter, dan urutan.
  Future<List<Kos>> searchKos(KosFilter filter);
}

/// Kontrak tambahan untuk operasi baca & CRUD kos milik pemilik tertentu.
abstract class OwnerKosRepository implements KosRepository {
  /// Mengambil daftar kos yang dimiliki oleh [ownerId].
  Future<List<Kos>> fetchKosByOwner(String ownerId);

  /// Mengunggah satu foto ke `<ownerId>/<file>` di bucket `kos-photos`.
  Future<String> uploadKosPhoto({
    required String ownerId,
    required KosPhotoUpload photo,
  });

  /// Menghapus foto di bucket `kos-photos` berdasarkan public URL-nya.
  Future<void> deleteKosPhotoByUrl(String publicUrl);

  /// Menambahkan listing kos baru ke database.
  Future<Kos> createKos(Kos kos);

  /// Memperbarui listing kos milik `ownerId`.
  Future<Kos> updateKos(Kos kos);

  /// Mengubah cepat status ketersediaan (`Tersedia` / `Penuh`) milik `ownerId`.
  Future<Kos> updateAvailabilityStatus({
    required String kosId,
    required String ownerId,
    required String status,
  });

  /// Menghapus listing kos milik `ownerId`.
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  });
}

/// Implementasi [KosRepository], [KosSearchRepository], dan [OwnerKosRepository] menggunakan Supabase.
class SupabaseKosRepository
    implements KosSearchRepository, OwnerKosRepository {
  SupabaseKosRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  @override
  Future<List<Kos>> fetchKosList() => searchKos(const KosFilter());

  @override
  Future<List<Kos>> fetchKosByOwner(String ownerId) async {
    final response = await _supabase
        .from('kos')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return response
        .map<Kos>((row) => Kos.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  @override
  Future<String> uploadKosPhoto({
    required String ownerId,
    required KosPhotoUpload photo,
  }) async {
    final safeName = photo.fileName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    final storagePath =
        '$ownerId/${DateTime.now().microsecondsSinceEpoch}_$safeName';

    await _supabase.storage.from(kosPhotosBucket).uploadBinary(
          storagePath,
          photo.bytes,
          fileOptions: FileOptions(
            contentType: photo.contentType,
            upsert: false,
          ),
        );

    return _supabase.storage.from(kosPhotosBucket).getPublicUrl(storagePath);
  }

  @override
  Future<void> deleteKosPhotoByUrl(String publicUrl) async {
    final storagePath = extractKosPhotoStoragePath(publicUrl);
    if (storagePath == null) {
      return;
    }
    await _supabase.storage.from(kosPhotosBucket).remove(<String>[storagePath]);
  }

  @override
  Future<Kos> createKos(Kos kos) async {
    final row = await _supabase
        .from('kos')
        .insert(kos.toWriteJson())
        .select()
        .single();

    return Kos.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<Kos> updateKos(Kos kos) async {
    final row = await _supabase
        .from('kos')
        .update(kos.toWriteJson())
        .eq('id', kos.id)
        .eq('owner_id', kos.ownerId)
        .select()
        .maybeSingle();

    if (row == null) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin mengubah kos ini.',
      );
    }

    return Kos.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<Kos> updateAvailabilityStatus({
    required String kosId,
    required String ownerId,
    required String status,
  }) async {
    final row = await _supabase
        .from('kos')
        .update(<String, dynamic>{'availability_status': status})
        .eq('id', kosId)
        .eq('owner_id', ownerId)
        .select()
        .maybeSingle();

    if (row == null) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin mengubah status kos ini.',
      );
    }

    return Kos.fromJson(Map<String, dynamic>.from(row));
  }

  @override
  Future<void> deleteKos({
    required String kosId,
    required String ownerId,
  }) async {
    final rows = await _supabase
        .from('kos')
        .delete()
        .eq('id', kosId)
        .eq('owner_id', ownerId)
        .select('id');

    if (rows.isEmpty) {
      throw const KosPermissionException(
        'Kos tidak ditemukan atau Anda tidak memiliki izin menghapus kos ini.',
      );
    }
  }

  @override
  Future<List<Kos>> searchKos(KosFilter filter) async {
    var query = _supabase.from('kos').select();

    final trimmedKeyword = filter.keyword.trim();
    if (trimmedKeyword.isNotEmpty) {
      final safeKeyword = trimmedKeyword
          .replaceAll(',', ' ')
          .replaceAll('(', ' ')
          .replaceAll(')', ' ')
          .trim();
      if (safeKeyword.isNotEmpty) {
        query = query.or(
          'name.ilike.%$safeKeyword%,address.ilike.%$safeKeyword%',
        );
      }
    }

    if (filter.kosType != null && filter.kosType!.isNotEmpty) {
      query = query.eq('kos_type', filter.kosType!);
    }

    if (filter.minPrice != null) {
      query = query.gte('monthly_price', filter.minPrice!);
    }

    if (filter.maxPrice != null) {
      query = query.lte('monthly_price', filter.maxPrice!);
    }

    if (filter.facilities.isNotEmpty) {
      query = query.contains('facilities', filter.facilities);
    }

    final orderedQuery = switch (filter.sortBy) {
      KosSortOption.cheapest => query
          .order('monthly_price', ascending: true)
          .order('created_at', ascending: false),
      KosSortOption.newest => query.order('created_at', ascending: false),
    };

    final response = await orderedQuery;
    return response
        .map<Kos>((row) => Kos.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }
}
