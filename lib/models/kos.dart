/// Representasi data listing kos sesuai skema tabel `public.kos` di Supabase.
class Kos {
  const Kos({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.address,
    required this.distanceMeters,
    required this.monthlyPrice,
    required this.kosType,
    required this.facilities,
    required this.availabilityStatus,
    required this.whatsappNumber,
    required this.photoUrls,
    required this.createdAt,
    required this.updatedAt,
    this.latitude,
    this.longitude,
  });

  /// Membentuk objek [Kos] dari JSON baris Supabase.
  factory Kos.fromJson(Map<String, dynamic> json) {
    final createdAt = DateTime.parse(json['created_at'] as String);
    final updatedAtRaw = json['updated_at'] as String?;

    return Kos(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      address: json['address'] as String,
      distanceMeters: (json['distance_meters'] as num).toInt(),
      monthlyPrice: (json['monthly_price'] as num).toInt(),
      kosType: json['kos_type'] as String,
      facilities: List<String>.unmodifiable(
        (json['facilities'] as List<dynamic>? ?? const <dynamic>[])
            .map((item) => item.toString()),
      ),
      availabilityStatus:
          (json['availability_status'] as String?) ?? 'Tersedia',
      whatsappNumber: json['whatsapp_number'] as String,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      photoUrls: List<String>.unmodifiable(
        (json['photo_urls'] as List<dynamic>? ?? const <dynamic>[])
            .map((item) => item.toString()),
      ),
      createdAt: createdAt,
      updatedAt:
          updatedAtRaw != null ? DateTime.parse(updatedAtRaw) : createdAt,
    );
  }

  final String id;
  final String ownerId;
  final String name;
  final String address;
  final int distanceMeters;
  final int monthlyPrice;
  final String kosType;
  final List<String> facilities;
  final String availabilityStatus;
  final String whatsappNumber;
  final double? latitude;
  final double? longitude;
  final List<String> photoUrls;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAvailable => availabilityStatus == 'Tersedia';

  bool get hasCoordinates => latitude != null && longitude != null;

  String? get primaryPhotoUrl => photoUrls.isNotEmpty ? photoUrls.first : null;

  /// Mengubah ke payload tulis (insert/update) tanpa kolom otomatis database.
  Map<String, dynamic> toWriteJson() {
    return <String, dynamic>{
      'owner_id': ownerId,
      'name': name,
      'address': address,
      'distance_meters': distanceMeters,
      'monthly_price': monthlyPrice,
      'kos_type': kosType,
      'facilities': facilities,
      'availability_status': availabilityStatus,
      'whatsapp_number': whatsappNumber,
      'latitude': latitude,
      'longitude': longitude,
      'photo_urls': photoUrls,
    };
  }

  /// Mengubah ke map JSON lengkap (termasuk id dan timestamp).
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      ...toWriteJson(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Kos copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? address,
    int? distanceMeters,
    int? monthlyPrice,
    String? kosType,
    List<String>? facilities,
    String? availabilityStatus,
    String? whatsappNumber,
    double? latitude,
    double? longitude,
    bool clearCoordinates = false,
    List<String>? photoUrls,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Kos(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      address: address ?? this.address,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      monthlyPrice: monthlyPrice ?? this.monthlyPrice,
      kosType: kosType ?? this.kosType,
      facilities: facilities ?? this.facilities,
      availabilityStatus: availabilityStatus ?? this.availabilityStatus,
      whatsappNumber: whatsappNumber ?? this.whatsappNumber,
      latitude: clearCoordinates ? null : (latitude ?? this.latitude),
      longitude: clearCoordinates ? null : (longitude ?? this.longitude),
      photoUrls: photoUrls ?? this.photoUrls,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
