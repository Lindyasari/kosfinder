import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// Mengelola state daftar kos publik (loading, data, kosong, dan error koneksi).
class KosListProvider extends ChangeNotifier {
  KosListProvider({KosRepository? repository})
      : _repository = repository ?? SupabaseKosRepository();

  final KosRepository _repository;

  List<Kos> _items = const <Kos>[];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<Kos> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos awal dari [KosRepository].
  Future<void> loadKosList() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchKosList();
      _items = List<Kos>.unmodifiable(result);
      _hasLoaded = true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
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
