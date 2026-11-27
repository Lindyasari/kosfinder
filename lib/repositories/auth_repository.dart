import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/user_profile.dart';

/// Pengecualian domain untuk alur autentikasi yang memerlukan pesan khusus ke UI.
class AuthFlowException implements Exception {
  const AuthFlowException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak autentikasi email/password dan pembacaan profil pengguna.
abstract class AuthRepository {
  Future<UserProfile?> getCurrentProfile();

  Future<UserProfile> signIn({
    required String email,
    required String password,
  });

  Future<UserProfile> signUp({
    required String email,
    required String password,
    required UserRole role,
  });

  Future<void> signOut();
}

/// Implementasi [AuthRepository] menggunakan Supabase Auth dan tabel `public.profiles`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository({this.client});

  final SupabaseClient? client;

  SupabaseClient get _supabase => client ?? Supabase.instance.client;

  @override
  Future<UserProfile?> getCurrentProfile() async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return null;
    }

    return _fetchProfile(
      userId: user.id,
      email: user.email ?? '',
    );
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();
    final response = await _supabase.auth.signInWithPassword(
      email: trimmedEmail,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw const AuthFlowException(
        'Gagal masuk. Periksa kembali email dan password Anda.',
      );
    }

    return _fetchProfile(
      userId: user.id,
      email: user.email ?? trimmedEmail,
    );
  }

  @override
  Future<UserProfile> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    final trimmedEmail = email.trim();
    final response = await _supabase.auth.signUp(
      email: trimmedEmail,
      password: password,
      data: <String, dynamic>{'role': role.value},
    );

    final user = response.user;
    if (user == null) {
      throw const AuthFlowException('Gagal mendaftar. Silakan coba lagi.');
    }

    if (response.session == null) {
      throw const AuthFlowException(
        'Pendaftaran berhasil. Silakan cek email untuk konfirmasi sebelum masuk.',
      );
    }

    return _fetchProfile(
      userId: user.id,
      email: user.email ?? trimmedEmail,
    );
  }

  @override
  Future<void> signOut() async {
    await _supabase.auth.signOut();
  }

  Future<UserProfile> _fetchProfile({
    required String userId,
    required String email,
  }) async {
    final row = await _supabase
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();

    return UserProfile.fromJson(
      Map<String, dynamic>.from(row),
      email: email,
    );
  }
}
