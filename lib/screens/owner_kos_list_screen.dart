import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_list_provider.dart';
import '../providers/owner_kos_provider.dart';
import '../widgets/kos_card.dart';
import 'kos_detail_screen.dart';
import 'kos_form_screen.dart';
import 'login_screen.dart';

/// Halaman area pemilik untuk menampilkan dan mengelola kos milik `owner_id` yang login.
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

  void _openForm({Kos? existingKos}) {
    context.read<OwnerKosProvider>().clearSubmitError();
    Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => KosFormScreen(existingKos: existingKos),
      ),
    );
  }

  Future<void> _toggleAvailability(Kos kos, String ownerId) async {
    final ownerKosProvider = context.read<OwnerKosProvider>();
    final kosListProvider = context.read<KosListProvider>();
    final updated = await ownerKosProvider.toggleAvailabilityStatus(
      kos: kos,
      ownerId: ownerId,
    );

    if (!mounted) {
      return;
    }

    if (updated != null) {
      kosListProvider.loadKosList();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Status "${updated.name}" diubah menjadi ${updated.availabilityStatus}.',
            ),
          ),
        );
    } else if (ownerKosProvider.submitError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(ownerKosProvider.submitError!)),
        );
    }
  }

  Future<void> _confirmAndDelete(Kos kos, String ownerId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Kos?'),
        content: Text(
          'Kos "${kos.name}" akan dihapus permanen beserta daftar favorit terkait.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) {
      return;
    }

    final ownerKosProvider = context.read<OwnerKosProvider>();
    final kosListProvider = context.read<KosListProvider>();
    final ok = await ownerKosProvider.deleteKos(kos: kos, ownerId: ownerId);

    if (!mounted) {
      return;
    }

    if (ok) {
      kosListProvider.loadKosList();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Kos berhasil dihapus.')),
        );
    } else if (ownerKosProvider.submitError != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(ownerKosProvider.submitError!)),
        );
    }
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: ownerKosProvider.isSubmitting ? null : () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Kos'),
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
        message:
            'Anda belum memiliki listing kos. Tekan Tambah Kos untuk membuat listing pertama Anda.',
        actionLabel: 'Muat Ulang',
        onAction: () => provider.loadOwnerKos(ownerId),
      );
    }

    return RefreshIndicator(
      onRefresh: () => provider.loadOwnerKos(ownerId),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 88),
        itemCount: provider.items.length,
        itemBuilder: (context, index) {
          final kos = provider.items[index];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KosCard(
                kos: kos,
                onTap: () => _openDetail(kos),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton.icon(
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _toggleAvailability(kos, ownerId),
                      icon: Icon(
                        kos.isAvailable
                            ? Icons.block_outlined
                            : Icons.check_circle_outline,
                        size: 18,
                      ),
                      label: Text(
                        kos.isAvailable ? 'Tandai Penuh' : 'Tandai Tersedia',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _openForm(existingKos: kos),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit'),
                    ),
                    TextButton.icon(
                      onPressed: provider.isSubmitting
                          ? null
                          : () => _confirmAndDelete(kos, ownerId),
                      icon: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      label: Text(
                        'Hapus',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
