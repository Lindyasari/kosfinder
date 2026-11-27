import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/supabase_config.dart';

void main() {
  group('SupabaseConfig', () {
    test('valid ketika url https dan anonKey terisi', () {
      const config = SupabaseConfig(
        url: 'https://contoh-proyek.supabase.co',
        anonKey: 'anon-key-contoh',
      );

      expect(config.isValid, isTrue);
      expect(config.validate(), isNull);
    });

    test('menolak url kosong', () {
      const config = SupabaseConfig(
        url: '',
        anonKey: 'anon-key-contoh',
      );

      expect(config.isValid, isFalse);
      expect(config.validate(), contains('SUPABASE_URL'));
    });

    test('menolak format url tidak valid', () {
      const config = SupabaseConfig(
        url: 'bukan-url-valid',
        anonKey: 'anon-key-contoh',
      );

      expect(config.isValid, isFalse);
      expect(config.validate(), contains('Format SUPABASE_URL'));
    });

    test('menolak anonKey kosong', () {
      const config = SupabaseConfig(
        url: 'https://contoh-proyek.supabase.co',
        anonKey: '',
      );

      expect(config.isValid, isFalse);
      expect(config.validate(), contains('SUPABASE_ANON_KEY'));
    });

    test('fromEnvironment default bernilai tidak valid saat dart-define kosong',
        () {
      final config = SupabaseConfig.fromEnvironment();

      expect(config.isValid, isFalse);
      expect(config.validate(), isNotNull);
    });
  });
}
