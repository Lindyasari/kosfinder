/// Batas minimal dan maksimal foto serta ukuran file sesuai PRD & Storage bucket.
const int minKosPhotos = 1;
const int maxKosPhotos = 3;
const int maxPhotoSizeBytes = 2 * 1024 * 1024;
const Set<String> allowedPhotoExtensions = <String>{'jpg', 'jpeg', 'png'};

final RegExp _whatsappRegex = RegExp(r'^62[0-9]{8,15}$');

/// Memvalidasi kolom teks wajib tidak kosong atau spasi saja.
String? validateRequiredText(String? value, {required String fieldName}) {
  if (value == null || value.trim().isEmpty) {
    return '$fieldName wajib diisi.';
  }
  return null;
}

/// Memvalidasi harga sewa bulanan bertipe angka bulat positif.
String? validateMonthlyPrice(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Harga sewa per bulan wajib diisi.';
  }
  final parsed = int.tryParse(trimmed);
  if (parsed == null || parsed <= 0) {
    return 'Masukkan harga sewa berupa angka lebih dari 0.';
  }
  return null;
}

/// Memvalidasi jarak ke kampus dalam satuan meter (>= 0).
String? validateDistanceMeters(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Jarak ke kampus (meter) wajib diisi.';
  }
  final parsed = int.tryParse(trimmed);
  if (parsed == null || parsed < 0) {
    return 'Masukkan jarak berupa angka meter minimal 0.';
  }
  return null;
}

/// Memvalidasi nomor WhatsApp diawali `62` tanpa tanda `+` (contoh: `6281234567890`).
String? validateWhatsappNumber(String? value) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return 'Nomor WhatsApp wajib diisi.';
  }
  if (trimmed.startsWith('+')) {
    return 'Nomor WhatsApp tidak boleh memakai tanda +. Awali dengan 62.';
  }
  if (trimmed.startsWith('0')) {
    return 'Nomor WhatsApp harus diawali 62, bukan 0 (contoh: 6281234567890).';
  }
  if (!_whatsappRegex.hasMatch(trimmed)) {
    return 'Format nomor WhatsApp harus diawali 62 dan berisi 10-17 digit angka.';
  }
  return null;
}

/// Memvalidasi pasangan koordinat GPS opsional (boleh kosong keduanya).
String? validateOptionalCoordinates(String? latValue, String? lngValue) {
  final latTrimmed = latValue?.trim() ?? '';
  final lngTrimmed = lngValue?.trim() ?? '';

  if (latTrimmed.isEmpty && lngTrimmed.isEmpty) {
    return null;
  }
  if (latTrimmed.isEmpty || lngTrimmed.isEmpty) {
    return 'Isi latitude dan longitude berpasangan, atau kosongkan keduanya.';
  }

  final lat = double.tryParse(latTrimmed);
  if (lat == null || lat < -90 || lat > 90) {
    return 'Latitude tidak valid (harus di antara -90 sampai 90).';
  }

  final lng = double.tryParse(lngTrimmed);
  if (lng == null || lng < -180 || lng > 180) {
    return 'Longitude tidak valid (harus di antara -180 sampai 180).';
  }

  return null;
}

/// Memvalidasi jumlah total foto per listing kos (minimal 1, maksimal 3).
String? validatePhotoCount(int totalPhotos) {
  if (totalPhotos < minKosPhotos) {
    return 'Unggah minimal $minKosPhotos foto kos.';
  }
  if (totalPhotos > maxKosPhotos) {
    return 'Maksimal $maxKosPhotos foto per kos.';
  }
  return null;
}

/// Memvalidasi format file (`JPG`/`PNG`) dan ukuran maksimal `2 MB` per foto.
String? validatePhotoFile({
  required String fileName,
  required int sizeBytes,
}) {
  final dotIndex = fileName.lastIndexOf('.');
  final ext = dotIndex >= 0
      ? fileName.substring(dotIndex + 1).trim().toLowerCase()
      : '';

  if (!allowedPhotoExtensions.contains(ext)) {
    return 'Format foto harus JPG atau PNG.';
  }
  if (sizeBytes <= 0) {
    return 'File foto kosong atau tidak terbaca.';
  }
  if (sizeBytes > maxPhotoSizeBytes) {
    return 'Ukuran setiap foto maksimal 2 MB.';
  }
  return null;
}
