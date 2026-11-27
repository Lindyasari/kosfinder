import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';
import '../repositories/auth_repository.dart';

/// Mengelola state autentikasi pengguna, peran tetap, loading, dan error koneksi.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthRepository? repository,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _repository = repository ?? SupabaseAuthRepository();

  final AuthRepository _repository;
  final Duration requestTimeout;

  UserProfile? _profile;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  UserProfile? get profile => _profile;
  UserRole? get role => _profile?.role;
  bool get isLoggedIn => _profile != null;
  bool get isGuest => _profile == null;
  bool get isPemilikKos => _profile?.isPemilikKos ?? false;
  bool get isPencariKos => _profile?.isPencariKos ?? false;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  /// Memulihkan sesi login aktif dan membaca peran dari `public.profiles`.
  Future<void> restoreSession() async {
    if (_isLoading) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.getCurrentProfile().timeout(requestTimeout);
    } catch (error) {
      _profile = null;
      _errorMessage = _mapErrorMessage(error);
    } finally {
      _isInitialized = true;
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk dengan email dan password lalu memuat profil pengguna.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository
          .signIn(
            email: email,
            password: password,
          )
          .timeout(requestTimeout);
      _isInitialized = true;
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mendaftarkan akun baru dengan peran tetap (`pencari_kos` / `pemilik_kos`).
  Future<bool> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository
          .signUp(
            email: email,
            password: password,
            role: role,
          )
          .timeout(requestTimeout);
      _isInitialized = true;
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari sesi aktif dan kembali ke mode guest.
  Future<bool> signOut() async {
    if (_isLoading) {
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _profile = null;
      return true;
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  String _mapErrorMessage(Object error) {
    if (error is SocketException || error is TimeoutException) {
      return 'Gagal terhubung ke internet. Periksa koneksi Anda lalu coba lagi.';
    }
    if (error is AuthFlowException) {
      return error.message;
    }
    if (error is AuthException) {
      final lower = error.message.toLowerCase();
      if (lower.contains('invalid login credentials')) {
        return 'Email atau password salah.';
      }
      if (lower.contains('already registered')) {
        return 'Email sudah terdaftar. Silakan masuk.';
      }
      if (lower.contains('socketexception') ||
          lower.contains('clientexception')) {
        return 'Gagal terhubung ke internet. Periksa koneksi Anda lalu coba lagi.';
      }
      return error.message;
    }
    if (error is PostgrestException) {
      return 'Gagal membaca profil pengguna dari server. Silakan coba lagi.';
    }
    final text = error.toString();
    if (text.contains('SocketException') || text.contains('ClientException')) {
      return 'Gagal terhubung ke internet. Periksa koneksi Anda lalu coba lagi.';
    }
    return 'Terjadi kesalahan autentikasi. Silakan coba lagi.';
  }
}
