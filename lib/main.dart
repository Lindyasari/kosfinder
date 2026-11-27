import 'package:flutter/material.dart';

import 'app.dart';
import 'core/supabase_config.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = SupabaseConfig.fromEnvironment();
  final configError = await initializeSupabase(config);

  runApp(
    KosFinderApp(
      config: config,
      configError: configError,
    ),
  );
}
