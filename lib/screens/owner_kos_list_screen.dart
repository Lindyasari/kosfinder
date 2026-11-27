import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/owner_kos_provider.dart';
import '../widgets/kos_card.dart';
import 'kos_detail_screen.dart';
import 'login_screen.dart';

/// Halaman area pemilik untuk menampilkan kos milik `owner_id` yang login.
/// Dilengkapi role guard agar hanya akun `pemilik_kos` yang dapat mengaksesnya.
class OwnerKosListScreen extends StatefulWidget {
  const OwnerKosListScreen({super.key});

  @override
  State<OwnerKosListScreen> createState() => _OwnerKosListScreenState();
}

class _OwnerKosListScreenState extends State<OwnerKosListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadIfAuthorized());
  }

  void _loadIfAuthorized() {
    if (!mounted) {
      return;
    }
    final authProvider = context.read<AuthProvider>();
    if (!authProvider.isPemilikKos || authProvider.profile == null) {
      return;
    }
    final ownerId = authProvider.profile!.id;
    final ownerKosProvider = context.read<OwnerKosProvider>();
    if ((!ownerKosProvider.hasLoaded ||
            ownerKosProvider.loadedOwnerId != ownerId) &&
        !ownerKosProvider.isLoading) {
      ownerKosProvider.loadOwnerKos(ownerId);
    }
  }

  void _openDetail(Kos kos) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KosDetailScreen(kos: kos),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();

    if (!authProvider.isLoggedIn || !authProvider.isPemilikKos) {
      return _UnauthorizedOwnerView(
        isGuest: authProvider.isGuest,
        onBack: () => Navigator.of(context).maybePop(),
        onLogin: () async {
          final ok = await Navigator.of(context).push<bool>(
            MaterialPageRoute<bool>(builder: (_) => const LoginScreen()),
          );
          if (ok == true && mounted) {
            _loadIfAuthorized();
          }
        },
      );
    }

    final ownerId = authProvider.profile!.id;
    final ownerKosProvider = context.watch<OwnerKosProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Kos Saya'),
      ),
      body: _buildOwnerBody(context, ownerKosProvider, ownerId),
    );
  }

  Widget _buildOwnerBody(
    BuildContext context,
    OwnerKosProvider provider,
    String ownerId,
  ) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.hasError && provider.items.isEmpty) {
      return _OwnerStateMessage(
        icon: Icons.wifi_off_outlined,
        title: 'Gagal Memuat Kos Anda',
        message: provider.errorMessage ?? 'Terjadi gangguan koneksi.',
        actionLabel: 'Coba Lagi',
        onAction: () => provider.loadOwnerKos(ownerId),
      );
    }

    if (provider.isEmpty) {
      return _OwnerStateMessage(
        icon: Icons.home_work_outlined,
        title: 'Belum Ada Kos Didaftarkan',
        message: 'Anda belum memiliki listing kos yang terdaftar pada akun ini.',
        actionLabel: 'Muat Ulang',
        onAction: () => provider.loadOwnerKos(ownerId),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadOwnerKos(ownerId),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: provider.items.length,
        itemBuilder: (context, index) {
          final kos = provider.items[index];
          return KosCard(
            kos: kos,
            onTap: () => _openDetail(kos),
          );
        },
      ),
    );
  }
}

class _UnauthorizedOwnerView extends StatelessWidget {
  const _UnauthorizedOwnerView({
    required this.isGuest,
    required this.onBack,
    required this.onLogin,
  });

  final bool isGuest;
  final VoidCallback onBack;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Area Pemilik Kos')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 56,
                color: colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Akses Ditolak',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                isGuest
                    ? 'Silakan masuk menggunakan akun Pemilik Kos untuk mengelola data kos.'
                    : 'Halaman ini hanya dapat diakses oleh pengguna dengan peran Pemilik Kos.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              if (isGuest) ...[
                FilledButton.icon(
                  onPressed: onLogin,
                  icon: const Icon(Icons.login),
                  label: const Text('Masuk sebagai Pemilik Kos'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton(
                onPressed: onBack,
                child: const Text('Kembali'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OwnerStateMessage extends StatelessWidget {
  const _OwnerStateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
