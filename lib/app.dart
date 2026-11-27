import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/supabase_config.dart';
import 'providers/auth_provider.dart';
import 'providers/kos_list_provider.dart';
import 'providers/owner_kos_provider.dart';
import 'repositories/auth_repository.dart';
import 'repositories/kos_repository.dart';
import 'screens/home_kos_list_screen.dart';
import 'screens/kos_form_screen.dart';
import 'screens/owner_kos_list_screen.dart';

/// Root widget aplikasi KosFinder.
class KosFinderApp extends StatelessWidget {
  const KosFinderApp({
    super.key,
    this.config = const SupabaseConfig(url: '', anonKey: ''),
    this.configError,
    this.kosRepository,
    this.authRepository,
  });

  static const String ownerKosRoute = '/owner-kos';
  static const String kosFormRoute = '/owner-kos/form';

  final SupabaseConfig config;
  final String? configError;
  final KosRepository? kosRepository;
  final AuthRepository? authRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SupabaseConfig>.value(value: config),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) {
            final provider = AuthProvider(repository: authRepository);
            if (configError == null || authRepository != null) {
              provider.restoreSession();
            }
            return provider;
          },
        ),
        ChangeNotifierProvider<KosListProvider>(
          create: (_) => KosListProvider(repository: kosRepository),
        ),
        ChangeNotifierProvider<OwnerKosProvider>(
          create: (_) => OwnerKosProvider(repository: kosRepository),
        ),
      ],
      child: MaterialApp(
        title: 'KosFinder',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: configError != null
            ? _StartupConfigErrorScreen(message: configError!)
            : const HomeKosListScreen(),
        routes: <String, WidgetBuilder>{
          ownerKosRoute: (_) => const OwnerKosListScreen(),
          kosFormRoute: (_) => const KosFormScreen(),
        },
      ),
    );
  }
}

class _StartupConfigErrorScreen extends StatelessWidget {
  const _StartupConfigErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KosFinder')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.settings_ethernet_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Konfigurasi Supabase Diperlukan',
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
