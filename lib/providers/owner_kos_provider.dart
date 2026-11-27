import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/kos_validators.dart';
import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Mengelola state daftar kos dan operasi CRUD milik pemilik kos yang login.
class OwnerKosProvider extends ChangeNotifier {
  OwnerKosProvider({
    KosRepository? repository,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _repository = repository ?? SupabaseKosRepository();

  final KosRepository _repository;
  final Duration requestTimeout;

  List<Kos> _items = const <Kos>[];
  bool _isLoading = false;
  bool _isSubmitting = false;
  bool _hasLoaded = false;
  String? _loadedOwnerId;
  String? _errorMessage;
  String? _submitError;

  List<Kos> get items => _items;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  bool get hasLoaded => _hasLoaded;
  String? get loadedOwnerId => _loadedOwnerId;
  String? get errorMessage => _errorMessage;
  String? get submitError => _submitError;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos milik [ownerId] dari repository.
  Future<void> loadOwnerKos(String ownerId) async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _fetchByOwner(ownerId).timeout(requestTimeout);
      _items = List<Kos>.unmodifiable(result);
      _loadedOwnerId = ownerId;
      _hasLoaded = true;
    } catch (error) {
      _errorMessage = _mapLoadErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan listing kos baru beserta 1–3 foto ke bucket `kos-photos`.
  Future<Kos?> createKos({
    required String ownerId,
    required String name,
    required String address,
    required int distanceMeters,
    required int monthlyPrice,
    required String kosType,
    required List<String> facilities,
    String availabilityStatus = 'Tersedia',
    required String whatsappNumber,
    double? latitude,
    double? longitude,
    required List<KosPhotoUpload> newPhotos,
  }) async {
    if (_isSubmitting) {
      return null;
    }

    final validationError = _validateSubmission(
      whatsappNumber: whatsappNumber,
      totalPhotoCount: newPhotos.length,
      newPhotos: newPhotos,
    );
    if (validationError != null) {
      _submitError = validationError;
      notifyListeners();
      return null;
    }

    final repo = _requireOwnerRepository();
    if (repo == null) {
      return null;
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final uploadedUrls = <String>[];
    try {
      for (final photo in newPhotos) {
        final url = await repo
            .uploadKosPhoto(ownerId: ownerId, photo: photo)
            .timeout(requestTimeout);
        uploadedUrls.add(url);
      }

      final now = DateTime.now().toUtc();
      final payload = Kos(
        id: '',
        ownerId: ownerId,
        name: name.trim(),
        address: address.trim(),
        distanceMeters: distanceMeters,
        monthlyPrice: monthlyPrice,
        kosType: kosType,
        facilities: List<String>.unmodifiable(facilities),
        availabilityStatus: availabilityStatus,
        whatsappNumber: whatsappNumber.trim(),
        latitude: latitude,
        longitude: longitude,
        photoUrls: List<String>.unmodifiable(uploadedUrls),
        createdAt: now,
        updatedAt: now,
      );

      final created = await repo.createKos(payload).timeout(requestTimeout);
      _items = List<Kos>.unmodifiable(<Kos>[created, ..._items]);
      _loadedOwnerId ??= ownerId;
      _hasLoaded = true;
      return created;
    } catch (error) {
      await _cleanupPhotosBestEffort(repo, uploadedUrls);
      _submitError = _mapSubmitErrorMessage(error, action: 'menambah');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Memperbarui listing kos milik sendiri dan menyinkronkan foto (1–3 foto).
  Future<Kos?> updateKos({
    required Kos existingKos,
    required String ownerId,
    required String name,
    required String address,
    required int distanceMeters,
    required int monthlyPrice,
    required String kosType,
    required List<String> facilities,
    required String availabilityStatus,
    required String whatsappNumber,
    double? latitude,
    double? longitude,
    required List<String> keptPhotoUrls,
    List<KosPhotoUpload> newPhotos = const <KosPhotoUpload>[],
  }) async {
    if (_isSubmitting) {
      return null;
    }

    if (existingKos.ownerId != ownerId) {
      _submitError = 'Anda tidak memiliki izin mengubah kos milik pemilik lain.';
      notifyListeners();
      return null;
    }

    final totalPhotos = keptPhotoUrls.length + newPhotos.length;
    final validationError = _validateSubmission(
      whatsappNumber: whatsappNumber,
      totalPhotoCount: totalPhotos,
      newPhotos: newPhotos,
    );
    if (validationError != null) {
      _submitError = validationError;
      notifyListeners();
      return null;
    }

    final repo = _requireOwnerRepository();
    if (repo == null) {
      return null;
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    final newlyUploadedUrls = <String>[];
    try {
      for (final photo in newPhotos) {
        final url = await repo
            .uploadKosPhoto(ownerId: ownerId, photo: photo)
            .timeout(requestTimeout);
        newlyUploadedUrls.add(url);
      }

      final finalPhotos = List<String>.unmodifiable(<String>[
        ...keptPhotoUrls,
        ...newlyUploadedUrls,
      ]);

      final updatedPayload = Kos(
        id: existingKos.id,
        ownerId: ownerId,
        name: name.trim(),
        address: address.trim(),
        distanceMeters: distanceMeters,
        monthlyPrice: monthlyPrice,
        kosType: kosType,
        facilities: List<String>.unmodifiable(facilities),
        availabilityStatus: availabilityStatus,
        whatsappNumber: whatsappNumber.trim(),
        latitude: latitude,
        longitude: longitude,
        photoUrls: finalPhotos,
        createdAt: existingKos.createdAt,
        updatedAt: DateTime.now().toUtc(),
      );

      final updated =
          await repo.updateKos(updatedPayload).timeout(requestTimeout);
      _items = List<Kos>.unmodifiable(
        _items.map((item) => item.id == updated.id ? updated : item),
      );

      final removedOldUrls = existingKos.photoUrls
          .where((oldUrl) => !keptPhotoUrls.contains(oldUrl))
          .toList();
      await _cleanupPhotosBestEffort(repo, removedOldUrls);

      return updated;
    } catch (error) {
      await _cleanupPhotosBestEffort(repo, newlyUploadedUrls);
      _submitError = _mapSubmitErrorMessage(error, action: 'mengubah');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Mengubah cepat status ketersediaan (`Tersedia` <-> `Penuh`) kos milik sendiri.
  Future<Kos?> toggleAvailabilityStatus({
    required Kos kos,
    required String ownerId,
  }) async {
    if (_isSubmitting) {
      return null;
    }

    if (kos.ownerId != ownerId) {
      _submitError =
          'Anda tidak memiliki izin mengubah status kos milik pemilik lain.';
      notifyListeners();
      return null;
    }

    final repo = _requireOwnerRepository();
    if (repo == null) {
      return null;
    }

    final nextStatus = kos.isAvailable ? 'Penuh' : 'Tersedia';
    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      final updated = await repo
          .updateAvailabilityStatus(
            kosId: kos.id,
            ownerId: ownerId,
            status: nextStatus,
          )
          .timeout(requestTimeout);
      _items = List<Kos>.unmodifiable(
        _items.map((item) => item.id == updated.id ? updated : item),
      );
      return updated;
    } catch (error) {
      _submitError = _mapSubmitErrorMessage(error, action: 'mengubah status');
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Menghapus kos milik sendiri beserta foto-fotonya di bucket `kos-photos`.
  Future<bool> deleteKos({
    required Kos kos,
    required String ownerId,
  }) async {
    if (_isSubmitting) {
      return false;
    }

    if (kos.ownerId != ownerId) {
      _submitError =
          'Anda tidak memiliki izin menghapus kos milik pemilik lain.';
      notifyListeners();
      return false;
    }

    final repo = _requireOwnerRepository();
    if (repo == null) {
      return false;
    }

    _isSubmitting = true;
    _submitError = null;
    notifyListeners();

    try {
      await repo
          .deleteKos(kosId: kos.id, ownerId: ownerId)
          .timeout(requestTimeout);
      _items = List<Kos>.unmodifiable(
        _items.where((item) => item.id != kos.id),
      );
      await _cleanupPhotosBestEffort(repo, kos.photoUrls);
      return true;
    } catch (error) {
      _submitError = _mapSubmitErrorMessage(error, action: 'menghapus');
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clearSubmitError() {
    if (_submitError != null) {
      _submitError = null;
      notifyListeners();
    }
  }

  /// Mengosongkan state daftar kos pemilik (misalnya saat logout).
  void clear() {
    _items = const <Kos>[];
    _isLoading = false;
    _isSubmitting = false;
    _hasLoaded = false;
    _loadedOwnerId = null;
    _errorMessage = null;
    _submitError = null;
    notifyListeners();
  }

  OwnerKosRepository? _requireOwnerRepository() {
    final repository = _repository;
    if (repository is OwnerKosRepository) {
      return repository;
    }
    _submitError = 'Repository tidak mendukung operasi kelola kos.';
    notifyListeners();
    return null;
  }

  String? _validateSubmission({
    required String whatsappNumber,
    required int totalPhotoCount,
    required List<KosPhotoUpload> newPhotos,
  }) {
    final waError = validateWhatsappNumber(whatsappNumber);
    if (waError != null) {
      return waError;
    }

    final countError = validatePhotoCount(totalPhotoCount);
    if (countError != null) {
      return countError;
    }

    for (final photo in newPhotos) {
      final fileError = validatePhotoFile(
        fileName: photo.fileName,
        sizeBytes: photo.bytes.length,
      );
      if (fileError != null) {
        return fileError;
      }
    }

    return null;
  }

  Future<void> _cleanupPhotosBestEffort(
    OwnerKosRepository repo,
    List<String> urls,
  ) async {
    for (final url in urls) {
      try {
        await repo.deleteKosPhotoByUrl(url);
      } catch (_) {
        // Kegagalan pembersihan foto sisa tidak menggagalkan respons utama.
      }
    }
  }

  Future<List<Kos>> _fetchByOwner(String ownerId) async {
    final repository = _repository;
    if (repository is OwnerKosRepository) {
      return repository.fetchKosByOwner(ownerId);
    }
    final allItems = await repository.fetchKosList();
    return allItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  String _mapLoadErrorMessage(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return 'Gagal memuat kos milik Anda. Periksa koneksi internet Anda lalu coba lagi.';
    }
    if (error is PostgrestException) {
      return 'Gagal mengambil data kos pemilik dari server. Silakan coba lagi.';
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('ClientException')) {
      return 'Gagal memuat kos milik Anda. Periksa koneksi internet Anda lalu coba lagi.';
    }
    return 'Terjadi kesalahan saat memuat daftar kos pemilik.';
  }

  String _mapSubmitErrorMessage(Object error, {required String action}) {
    if (error is KosPermissionException) {
      return error.message;
    }
    if (error is SocketException || error is TimeoutException) {
      return 'Gagal $action kos. Periksa koneksi internet Anda lalu coba lagi.';
    }
    if (error is StorageException) {
      return 'Gagal mengunggah/mengelola foto kos: ${error.message}';
    }
    if (error is PostgrestException) {
      if (error.code == '42501') {
        return 'Akses ditolak oleh aturan keamanan server (RLS).';
      }
      return 'Gagal $action data kos di server. Silakan coba lagi.';
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('ClientException')) {
      return 'Gagal $action kos. Periksa koneksi internet Anda lalu coba lagi.';
    }
    return 'Terjadi kesalahan saat $action data kos.';
  }
}
