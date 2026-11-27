import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/user_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({
    this.initialProfile,
    this.onSignIn,
    this.onSignUp,
    this.onGetCurrentProfile,
  });

  UserProfile? initialProfile;
  final Future<UserProfile> Function(String email, String password)? onSignIn;
  final Future<UserProfile> Function(
    String email,
    String password,
    UserRole role,
  )? onSignUp;
  final Future<UserProfile?> Function()? onGetCurrentProfile;

  @override
  Future<UserProfile?> getCurrentProfile() async {
    if (onGetCurrentProfile != null) {
      return onGetCurrentProfile!();
    }
    return initialProfile;
  }

  @override
  Future<UserProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (onSignIn != null) {
      return onSignIn!(email, password);
    }
    return initialProfile!;
  }

  @override
  Future<UserProfile> signUp({
    required String email,
    required String password,
    required UserRole role,
  }) async {
    if (onSignUp != null) {
      return onSignUp!(email, password, role);
    }
    return UserProfile(
      id: 'user-new',
      email: email,
      role: role,
      createdAt: DateTime.utc(2026, 11, 27),
    );
  }

  @override
  Future<void> signOut() async {
    initialProfile = null;
  }
}

UserProfile _sampleProfile({
  String id = 'user-1',
  String email = 'pemilik@example.com',
  UserRole role = UserRole.pemilikKos,
}) {
  return UserProfile(
    id: id,
    email: email,
    role: role,
    createdAt: DateTime.utc(2026, 11, 27),
  );
}

void main() {
  group('UserProfile model', () {
    test('mem-parsing JSON public.profiles dan mengecek role', () {
      final owner = UserProfile.fromJson(
        <String, dynamic>{
          'id': 'owner-1',
          'role': 'pemilik_kos',
          'created_at': '2026-11-27T08:00:00Z',
        },
        email: 'owner@example.com',
      );

      expect(owner.id, 'owner-1');
      expect(owner.email, 'owner@example.com');
      expect(owner.role, UserRole.pemilikKos);
      expect(owner.isPemilikKos, isTrue);
      expect(owner.isPencariKos, isFalse);

      expect(
        () => UserRole.fromValue('admin'),
        throwsArgumentError,
      );
    });
  });

  group('AuthProvider', () {
    test('state awal berada pada mode guest', () {
      final provider = AuthProvider(repository: _FakeAuthRepository());

      expect(provider.isGuest, isTrue);
      expect(provider.isLoggedIn, isFalse);
      expect(provider.isPemilikKos, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.isInitialized, isFalse);
      expect(provider.errorMessage, isNull);
    });

    test('restoreSession membaca role dari public.profiles', () async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(
          initialProfile: _sampleProfile(role: UserRole.pemilikKos),
        ),
      );

      await provider.restoreSession();

      expect(provider.isInitialized, isTrue);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.isPemilikKos, isTrue);
      expect(provider.role, UserRole.pemilikKos);
      expect(provider.hasError, isFalse);
    });

    test('signIn sukses memperbarui profile, role, dan status loading',
        () async {
      final loadingStates = <bool>[];
      final provider = AuthProvider(
        repository: _FakeAuthRepository(
          onSignIn: (email, password) async => _sampleProfile(
            email: email,
            role: UserRole.pemilikKos,
          ),
        ),
      );
      provider.addListener(() {
        loadingStates.add(provider.isLoading);
      });

      final ok = await provider.signIn(
        email: 'pemilik@example.com',
        password: 'password123',
      );

      expect(ok, isTrue);
      expect(loadingStates, [true, false]);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.isPemilikKos, isTrue);
      expect(provider.errorMessage, isNull);
    });

    test('signUp sukses menyimpan peran pencari_kos atau pemilik_kos',
        () async {
      final provider = AuthProvider(repository: _FakeAuthRepository());

      final ok = await provider.signUp(
        email: 'mhs@example.com',
        password: 'password123',
        role: UserRole.pencariKos,
      );

      expect(ok, isTrue);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.isPencariKos, isTrue);
      expect(provider.isPemilikKos, isFalse);
    });

    test('signOut membersihkan sesi dan kembali menjadi guest', () async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(
          initialProfile: _sampleProfile(role: UserRole.pemilikKos),
        ),
      );

      await provider.restoreSession();
      expect(provider.isLoggedIn, isTrue);

      final signedOut = await provider.signOut();
      expect(signedOut, isTrue);
      expect(provider.isGuest, isTrue);
      expect(provider.isPemilikKos, isFalse);
      expect(provider.profile, isNull);
    });

    test('menangani SocketException, TimeoutException, dan AuthException',
        () async {
      final offlineProvider = AuthProvider(
        repository: _FakeAuthRepository(
          onSignIn: (_, _) async => throw const SocketException('Offline'),
        ),
      );
      expect(
        await offlineProvider.signIn(email: 'a@b.com', password: '123'),
        isFalse,
      );
      expect(offlineProvider.errorMessage, contains('koneksi'));

      final timeoutProvider = AuthProvider(
        repository: _FakeAuthRepository(
          onSignUp: (_, _, _) async => throw TimeoutException('Timeout'),
        ),
      );
      expect(
        await timeoutProvider.signUp(
          email: 'a@b.com',
          password: '123',
          role: UserRole.pemilikKos,
        ),
        isFalse,
      );
      expect(timeoutProvider.errorMessage, contains('koneksi'));

      final invalidCredsProvider = AuthProvider(
        repository: _FakeAuthRepository(
          onSignIn: (_, _) async =>
              throw const AuthException('Invalid login credentials'),
        ),
      );
      expect(
        await invalidCredsProvider.signIn(email: 'a@b.com', password: 'wrong'),
        isFalse,
      );
      expect(invalidCredsProvider.errorMessage, 'Email atau password salah.');

      invalidCredsProvider.clearError();
      expect(invalidCredsProvider.errorMessage, isNull);

      final dbErrorProvider = AuthProvider(
        repository: _FakeAuthRepository(
          onGetCurrentProfile: () async =>
              throw const PostgrestException(message: 'Failed'),
        ),
      );
      await dbErrorProvider.restoreSession();
      expect(dbErrorProvider.isInitialized, isTrue);
      expect(dbErrorProvider.isGuest, isTrue);
      expect(dbErrorProvider.errorMessage, contains('profil'));
    });

    test('restoreSession dan signIn berhenti loading saat request hang',
        () async {
      final provider = AuthProvider(
        repository: _FakeAuthRepository(
          onGetCurrentProfile: () => Completer<UserProfile?>().future,
          onSignIn: (_, _) => Completer<UserProfile>().future,
        ),
        requestTimeout: const Duration(milliseconds: 50),
      );

      await provider.restoreSession();
      expect(provider.isLoading, isFalse);
      expect(provider.isInitialized, isTrue);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, contains('koneksi'));

      final ok = await provider.signIn(
        email: 'pemilik@example.com',
        password: 'password123',
      );
      expect(ok, isFalse);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, contains('koneksi'));
    });
  });
}
