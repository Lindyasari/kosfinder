import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app.dart';
import '../core/formatters.dart';
import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_list_provider.dart';
import '../providers/owner_kos_provider.dart';
import '../repositories/kos_repository.dart';
import '../widgets/kos_card.dart';
import '../widgets/kos_filter_sheet.dart';
import 'about_screen.dart';
import 'kos_detail_screen.dart';
import 'login_screen.dart';

/// Beranda utama daftar kos publik untuk pencari kos (termasuk mode guest).
class HomeKosListScreen extends StatefulWidget {
  const HomeKosListScreen({super.key});

  @override
  State<HomeKosListScreen> createState() => _HomeKosListScreenState();
}

class _HomeKosListScreenState extends State<HomeKosListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final provider = context.read<KosListProvider>();
      _searchController.text = provider.filter.keyword;
      if (!provider.hasLoaded && !provider.isLoading) {
        provider.loadKosList();
      }
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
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

  void _openLogin() {
    context.read<AuthProvider>().clearError();
    Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  void _openOwnerKos() {
    Navigator.of(context).pushNamed(KosFinderApp.ownerKosRoute);
  }

  Future<void> _handleSignOut() async {
    final authProvider = context.read<AuthProvider>();
    final ownerKosProvider = context.read<OwnerKosProvider>();
    final ok = await authProvider.signOut();
    if (!mounted) {
      return;
    }
    if (ok) {
      ownerKosProvider.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Anda telah keluar dari akun.')),
        );
    } else if (authProvider.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(authProvider.errorMessage!)),
        );
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) {
        return;
      }
      context.read<KosListProvider>().setKeyword(value);
    });
  }

  void _onSearchSubmitted(String value) {
    _searchDebounce?.cancel();
    context.read<KosListProvider>().setKeyword(value);
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    context.read<KosListProvider>().setKeyword('');
  }

  Future<void> _openFilterSheet() async {
    final provider = context.read<KosListProvider>();
    final updatedFilter = await showKosFilterSheet(
      context,
      initialFilter: provider.filter,
    );
    if (updatedFilter != null && mounted) {
      await provider.applyFilter(updatedFilter);
    }
  }

  Future<void> _resetAllFilters() async {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    await context.read<KosListProvider>().resetFilters();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosListProvider>();
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder'),
        actions: [
          if (authProvider.isPemilikKos)
            TextButton.icon(
              onPressed: _openOwnerKos,
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Kelola Kos'),
            ),
          if (authProvider.isGuest)
            TextButton.icon(
              onPressed: _openLogin,
              icon: const Icon(Icons.login),
              label: const Text('Masuk'),
            )
          else
            TextButton.icon(
              onPressed: authProvider.isLoading ? null : _handleSignOut,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          IconButton(
            onPressed: _openAbout,
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang Aplikasi',
          ),
        ],
      ),
      body: Column(
        children: [
          if (authProvider.isLoggedIn)
            _LoggedInAccountBar(
              email: authProvider.profile!.email,
              roleLabel: authProvider.role!.label,
            ),
          _SearchAndFilterBar(
            controller: _searchController,
            hasActiveFilter: provider.hasActiveFilter,
            onChanged: _onSearchChanged,
            onSubmitted: _onSearchSubmitted,
            onClearSearch: _clearSearch,
            onOpenFilter: _openFilterSheet,
          ),
          if (provider.hasActiveFilter)
            _ActiveFilterSummary(
              filter: provider.filter,
              onReset: _resetAllFilters,
            ),
          if (provider.isLoading && provider.items.isNotEmpty)
            const LinearProgressIndicator(minHeight: 2),
          if (provider.hasError && provider.items.isNotEmpty)
            MaterialBanner(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              content: Text(
                provider.errorMessage ?? 'Gagal memperbarui daftar kos.',
              ),
              actions: [
                TextButton(
                  onPressed: provider.loadKosList,
                  child: const Text('Coba Lagi'),
                ),
              ],
            ),
          Expanded(child: _buildBody(context, provider)),
        ],
      ),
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
      if (provider.hasActiveFilter) {
        return _MessageStateView(
          icon: Icons.search_off_outlined,
          title: 'Kos Tidak Ditemukan',
          message:
              'Tidak ada kos yang cocok dengan kata kunci atau filter pencarian Anda.',
          actionLabel: 'Reset Filter',
          onAction: _resetAllFilters,
        );
      }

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

class _LoggedInAccountBar extends StatelessWidget {
  const _LoggedInAccountBar({
    required this.email,
    required this.roleLabel,
  });

  final String email;
  final String roleLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final text = email.isNotEmpty ? '$email ($roleLabel)' : roleLabel;

    return Container(
      width: double.infinity,
      color: colorScheme.primaryContainer.withAlpha(120),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: 16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Masuk sebagai $text',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchAndFilterBar extends StatelessWidget {
  const _SearchAndFilterBar({
    required this.controller,
    required this.hasActiveFilter,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClearSearch,
    required this.onOpenFilter,
  });

  final TextEditingController controller;
  final bool hasActiveFilter;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClearSearch;
  final VoidCallback onOpenFilter;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              textInputAction: TextInputAction.search,
              onChanged: onChanged,
              onSubmitted: onSubmitted,
              decoration: InputDecoration(
                hintText: 'Cari nama kos atau alamat...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        onPressed: onClearSearch,
                        icon: const Icon(Icons.clear),
                        tooltip: 'Hapus kata kunci',
                      )
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Badge(
            isLabelVisible: hasActiveFilter,
            child: OutlinedButton.icon(
              onPressed: onOpenFilter,
              icon: Icon(
                Icons.tune,
                color: hasActiveFilter ? colorScheme.primary : null,
              ),
              label: const Text('Filter'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveFilterSummary extends StatelessWidget {
  const _ActiveFilterSummary({
    required this.filter,
    required this.onReset,
  });

  final KosFilter filter;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final chips = <String>[
      if (filter.sortBy == KosSortOption.cheapest) 'Termurah',
      if (filter.kosType != null) filter.kosType!,
      if (filter.minPrice != null) 'Min ${formatRupiah(filter.minPrice!)}',
      if (filter.maxPrice != null) 'Maks ${formatRupiah(filter.maxPrice!)}',
      ...filter.facilities,
    ];

    if (chips.isEmpty && filter.keyword.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: chips
                    .map(
                      (label) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: Chip(
                          label: Text(label),
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          TextButton(
            onPressed: onReset,
            child: const Text('Reset'),
          ),
        ],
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
