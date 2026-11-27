import 'package:url_launcher/url_launcher.dart';

import '../models/kos.dart';

/// Membangun URI Google Maps dari koordinat GPS jika tersedia,
/// atau fallback ke pencarian teks alamat kos jika koordinat kosong.
Uri buildGoogleMapsUri(Kos kos) {
  final query = kos.hasCoordinates
      ? '${kos.latitude},${kos.longitude}'
      : kos.address.trim();

  return Uri.https(
    'www.google.com',
    '/maps/search/',
    <String, String>{
      'api': '1',
      'query': query,
    },
  );
}

/// Membangun URI WhatsApp dengan pesan otomatis berisi nama kos.
Uri buildWhatsAppUri(Kos kos) {
  final digitsOnly = kos.whatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
  final message =
      'Halo, saya tertarik dengan kos "${kos.name}" di KosFinder. Apakah masih tersedia kamar?';

  return Uri.https(
    'wa.me',
    '/$digitsOnly',
    <String, String>{
      'text': message,
    },
  );
}

/// Kontrak peluncuran tautan eksternal (Google Maps / WhatsApp).
abstract class ExternalLauncher {
  Future<bool> launchExternalUrl(Uri uri);
}

/// Implementasi [ExternalLauncher] menggunakan package `url_launcher`.
class UrlLauncherExternalLauncher implements ExternalLauncher {
  const UrlLauncherExternalLauncher();

  @override
  Future<bool> launchExternalUrl(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
