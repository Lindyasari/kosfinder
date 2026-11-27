import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/kos_list_provider.dart';
import '../widgets/kos_card.dart';
import 'about_screen.dart';
import 'kos_detail_screen.dart';

/// Beranda utama daftar kos publik untuk pencari kos (termasuk mode guest).
class HomeKosListScreen extends StatefulWidget {
  const HomeKosListScreen({super.key});

  @override
  State<HomeKosListScreen> createState() => _HomeKosListScreenState();
}

class _HomeKosListScreenState extends State<HomeKosListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final provider = context.read<KosListProvider>();
      if (!provider.hasLoaded && !provider.isLoading) {
        provider.loadKosList();
      }
    });
  }

  void _openAbout() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      ),
    );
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
    final provider = context.watch<KosListProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          IconButton(
            onPressed: _openAbout,
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
          ),
        ],
      ),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, KosListProvider provider) {
    if (provider.isLoading && provider.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.hasError && provider.items.isEmpty) {
      return _MessageStateView(
        icon: Icons.wifi_off_outlined,
        title: 'Gagal Memuat Data',
        message: provider.errorMessage ?? 'Terjadi gangguan koneksi.',
        actionLabel: 'Coba Lagi',
        onAction: provider.loadKosList,
      );
    }

    if (provider.isEmpty) {
      return _MessageStateView(
        icon: Icons.search_off_outlined,
        title: 'Belum Ada Kos Tersedia',
        message: 'Data listing kos masih kosong untuk saat ini.',
        actionLabel: 'Muat Ulang',
        onAction: provider.loadKosList,
      );
    }

    return RefreshIndicator(
      onRefresh: provider.loadKosList,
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

class _MessageStateView extends StatelessWidget {
  const _MessageStateView({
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
