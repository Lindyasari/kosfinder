import 'package:flutter/foundation.dart';

import '../core/external_launcher.dart';
import '../models/kos.dart';

/// Mengelola state halaman detail kos dan aksi peluncuran Google Maps / WhatsApp.
class KosDetailProvider extends ChangeNotifier {
  KosDetailProvider({
    required this.kos,
    ExternalLauncher? launcher,
  }) : _launcher = launcher ?? const UrlLauncherExternalLauncher();

  final Kos kos;
  final ExternalLauncher _launcher;

  bool _isLaunching = false;
  String? _actionError;

  bool get isLaunching => _isLaunching;
  String? get actionError => _actionError;

  Future<bool> openGoogleMaps() async {
    return _launch(
      uri: buildGoogleMapsUri(kos),
      failureMessage: 'Gagal membuka Google Maps pada perangkat ini.',
    );
  }

  Future<bool> openWhatsApp() async {
    return _launch(
      uri: buildWhatsAppUri(kos),
      failureMessage:
          'Gagal membuka WhatsApp. Pastikan WhatsApp terpasang di perangkat.',
    );
  }

  void clearActionError() {
    if (_actionError != null) {
      _actionError = null;
      notifyListeners();
    }
  }

  Future<bool> _launch({
    required Uri uri,
    required String failureMessage,
  }) async {
    if (_isLaunching) {
      return false;
    }

    _isLaunching = true;
    _actionError = null;
    notifyListeners();

    try {
      final launched = await _launcher.launchExternalUrl(uri);
      if (!launched) {
        _actionError = failureMessage;
      }
      return launched;
    } catch (_) {
      _actionError = failureMessage;
      return false;
    } finally {
      _isLaunching = false;
      notifyListeners();
    }
  }
}
