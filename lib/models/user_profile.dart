/// Peran tetap pengguna yang dipilih saat registrasi.
enum UserRole {
  pencariKos(value: 'pencari_kos', label: 'Pencari Kos'),
  pemilikKos(value: 'pemilik_kos', label: 'Pemilik Kos');

  const UserRole({
    required this.value,
    required this.label,
  });

  final String value;
  final String label;

  static UserRole fromValue(String rawRole) {
    for (final role in UserRole.values) {
      if (role.value == rawRole) {
        return role;
      }
    }
    throw ArgumentError.value(rawRole, 'rawRole', 'Peran pengguna tidak valid');
  }
}

/// Representasi profil pengguna pada tabel `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.role,
    required this.createdAt,
  });

  factory UserProfile.fromJson(
    Map<String, dynamic> json, {
    String email = '',
  }) {
    return UserProfile(
      id: json['id'] as String,
      email: email,
      role: UserRole.fromValue(json['role'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String email;
  final UserRole role;
  final DateTime createdAt;

  bool get isPemilikKos => role == UserRole.pemilikKos;

  bool get isPencariKos => role == UserRole.pencariKos;
}
