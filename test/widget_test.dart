import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/app.dart';
import 'package:kosfinder/core/supabase_config.dart';

void main() {
  testWidgets('Menampilkan pesan error konfigurasi saat configError ada', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const KosFinderApp(
        configError: 'SUPABASE_URL belum diatur.',
      ),
    );

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Konfigurasi Supabase Diperlukan'), findsOneWidget);
    expect(find.text('SUPABASE_URL belum diatur.'), findsOneWidget);
  });

  testWidgets('Menampilkan shell awal saat konfigurasi siap', (
    WidgetTester tester,
  ) async {
    const validConfig = SupabaseConfig(
      url: 'https://contoh-proyek.supabase.co',
      anonKey: 'anon-key-contoh',
    );

    await tester.pumpWidget(
      const KosFinderApp(config: validConfig),
    );

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('KosFinder Siap Digunakan'), findsOneWidget);
  });
}
