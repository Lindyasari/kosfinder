import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Mengelola state daftar kos publik beserta pencarian, filter, dan pengurutan.
class KosListProvider extends ChangeNotifier {
  KosListProvider({
    KosRepository? repository,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _repository = repository ?? SupabaseKosRepository();

  final KosRepository _repository;
  final Duration requestTimeout;

  List<Kos> _items = const <Kos>[];
  KosFilter _filter = const KosFilter();
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  int _requestToken = 0;

  List<Kos> get items => _items;
  KosFilter get filter => _filter;
  bool get hasActiveFilter => _filter.hasActiveFilter;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos sesuai [filter] aktif saat ini.
  Future<void> loadKosList() async {
    final token = ++_requestToken;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _fetchWithCurrentFilter().timeout(requestTimeout);
      if (token != _requestToken) {
        return;
      }
      _items = List<Kos>.unmodifiable(result);
      _hasLoaded = true;
    } catch (error) {
      if (token != _requestToken) {
        return;
      }
      _errorMessage = _mapErrorMessage(error);
    } finally {
      if (token == _requestToken) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Memperbarui kata kunci pencarian lalu memuat ulang daftar kos.
  Future<void> setKeyword(String keyword) async {
    _filter = _filter.copyWith(keyword: keyword);
    await loadKosList();
  }

  /// Menerapkan filter dan pengurutan baru lalu memuat ulang daftar kos.
  Future<void> applyFilter(KosFilter newFilter) async {
    _filter = newFilter;
    await loadKosList();
  }

  /// Mengatur ulang seluruh pencarian, filter, dan urutan ke bawaan.
  Future<void> resetFilters() async {
    _filter = const KosFilter();
    await loadKosList();
  }

  Future<List<Kos>> _fetchWithCurrentFilter() async {
    final repository = _repository;
    if (repository is KosSearchRepository) {
      return repository.searchKos(_filter);
    }
    final allItems = await repository.fetchKosList();
    return applyKosFilter(allItems, _filter);
  }

  String _mapErrorMessage(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return 'Gagal memuat daftar kos. Periksa koneksi internet Anda lalu coba lagi.';
    }
    if (error is PostgrestException) {
      return 'Gagal mengambil data kos dari server. Silakan coba lagi.';
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('ClientException')) {
      return 'Gagal memuat daftar kos. Periksa koneksi internet Anda lalu coba lagi.';
    }
    return 'Terjadi kesalahan saat memuat daftar kos. Silakan coba lagi.';
  }
}
