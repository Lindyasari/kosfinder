import 'package:intl/intl.dart';

final NumberFormat _rupiahDecimalFormat = NumberFormat.decimalPattern('id_ID');

/// Memformat angka harga menjadi format Rupiah (contoh: `Rp 750.000`).
String formatRupiah(int amount) {
  final formatted = _rupiahDecimalFormat.format(amount.abs());
  if (amount < 0) {
    return '-Rp $formatted';
  }
  return 'Rp $formatted';
}

/// Memformat harga sewa bulanan (contoh: `Rp 750.000 / bulan`).
String formatMonthlyPrice(int monthlyPrice) {
  return '${formatRupiah(monthlyPrice)} / bulan';
}

/// Memformat jarak dalam meter menjadi `m` (< 1000 m) atau `km` desimal (>= 1000 m).
String formatDistance(int distanceMeters) {
  if (distanceMeters < 0) {
    return '0 m';
  }
  if (distanceMeters < 1000) {
    return '$distanceMeters m';
  }
  final km = distanceMeters / 1000.0;
  return '${km.toStringAsFixed(1)} km';
}
