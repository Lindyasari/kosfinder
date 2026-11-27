import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Mengelola state daftar kos milik pemilik kos yang sedang login.
class OwnerKosProvider extends ChangeNotifier {
  OwnerKosProvider({KosRepository? repository})
      : _repository = repository ?? SupabaseKosRepository();

  final KosRepository _repository;

  List<Kos> _items = const <Kos>[];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _loadedOwnerId;
  String? _errorMessage;

  List<Kos> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get loadedOwnerId => _loadedOwnerId;
  String? get errorMessage => _errorMessage;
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
      final result = await _fetchByOwner(ownerId);
      _items = List<Kos>.unmodifiable(result);
      _loadedOwnerId = ownerId;
      _hasLoaded = true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengosongkan state daftar kos pemilik (misalnya saat logout).
  void clear() {
    _items = const <Kos>[];
    _isLoading = false;
    _hasLoaded = false;
    _loadedOwnerId = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<List<Kos>> _fetchByOwner(String ownerId) async {
    final repository = _repository;
    if (repository is OwnerKosRepository) {
      return repository.fetchKosByOwner(ownerId);
    }
    final allItems = await repository.fetchKosList();
    return allItems.where((kos) => kos.ownerId == ownerId).toList();
  }

  String _mapErrorMessage(Object error) {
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
}
