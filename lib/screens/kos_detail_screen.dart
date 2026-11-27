import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/external_launcher.dart';
import '../core/formatters.dart';
import '../models/kos.dart';
import '../providers/kos_detail_provider.dart';

/// Halaman detail informasi kos, tombol Google Maps, dan kontak WhatsApp pemilik.
class KosDetailScreen extends StatelessWidget {
  const KosDetailScreen({
    super.key,
    required this.kos,
    this.externalLauncher,
  });

  final Kos kos;
  final ExternalLauncher? externalLauncher;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<KosDetailProvider>(
      create: (_) => KosDetailProvider(
        kos: kos,
        launcher: externalLauncher,
      ),
      child: const _KosDetailView(),
    );
  }
}

class _KosDetailView extends StatefulWidget {
  const _KosDetailView();

  @override
  State<_KosDetailView> createState() => _KosDetailViewState();
}

class _KosDetailViewState extends State<_KosDetailView> {
  int _currentPhotoIndex = 0;

  Future<void> _handleOpenMaps(BuildContext context) async {
    final provider = context.read<KosDetailProvider>();
    final ok = await provider.openGoogleMaps();
    if (!ok && context.mounted && provider.actionError != null) {
      _showErrorSnackBar(context, provider.actionError!);
    }
  }

  Future<void> _handleOpenWhatsApp(BuildContext context) async {
    final provider = context.read<KosDetailProvider>();
    final ok = await provider.openWhatsApp();
    if (!ok && context.mounted && provider.actionError != null) {
      _showErrorSnackBar(context, provider.actionError!);
    }
  }

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<KosDetailProvider>();
    final kos = provider.kos;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(kos.name)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PhotoGallery(
              photoUrls: kos.photoUrls,
              currentIndex: _currentPhotoIndex,
              onPageChanged: (index) {
                setState(() => _currentPhotoIndex = index);
              },
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _DetailBadge(
                        label: kos.kosType,
                        backgroundColor: colorScheme.secondaryContainer,
                        foregroundColor: colorScheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 8),
                      _DetailBadge(
                        label: kos.availabilityStatus,
                        icon: kos.isAvailable
                            ? Icons.check_circle_outline
                            : Icons.block_outlined,
                        backgroundColor: kos.isAvailable
                            ? colorScheme.primaryContainer
                            : colorScheme.errorContainer,
                        foregroundColor: kos.isAvailable
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onErrorContainer,
                      ),
                    ],
                  ),
                  if (!kos.isAvailable) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.errorContainer.withAlpha(140),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.info_outline,
                            size: 18,
                            color: colorScheme.onErrorContainer,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Saat ini kamar kos berstatus Penuh.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Text(
                    kos.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatMonthlyPrice(kos.monthlyPrice),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 28),
                  _InfoRow(
                    icon: Icons.directions_walk_outlined,
                    label: 'Jarak ke Kampus',
                    value: formatDistance(kos.distanceMeters),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'Alamat',
                    value: kos.address,
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.gps_fixed_outlined,
                    label: 'Koordinat GPS',
                    value: kos.hasCoordinates
                        ? '${kos.latitude}, ${kos.longitude}'
                        : 'Tidak dicantumkan (peta memakai alamat)',
                  ),
                  const Divider(height: 28),
                  Text(
                    'Fasilitas',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (kos.facilities.isEmpty)
                    Text(
                      'Tidak ada fasilitas tambahan tercantum.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: kos.facilities
                          .map((facility) => Chip(label: Text(facility)))
                          .toList(),
                    ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: provider.isLaunching
                          ? null
                          : () => _handleOpenMaps(context),
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Buka di Google Maps'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: provider.isLaunching
                          ? null
                          : () => _handleOpenWhatsApp(context),
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('Hubungi Pemilik via WhatsApp'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({
    required this.photoUrls,
    required this.currentIndex,
    required this.onPageChanged,
  });

  final List<String> photoUrls;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (photoUrls.isEmpty) {
      return SizedBox(
        height: 220,
        width: double.infinity,
        child: ColoredBox(
          color: colorScheme.surfaceContainerHighest,
          child: Center(
            child: Icon(
              Icons.home_work_outlined,
              size: 64,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: photoUrls.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              return Image.network(
                photoUrls[index],
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (_, _, _) => ColoredBox(
                  color: colorScheme.surfaceContainerHighest,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                loadingBuilder: (_, child, progress) {
                  if (progress == null) {
                    return child;
                  }
                  return ColoredBox(
                    color: colorScheme.surfaceContainerHighest,
                    child: const Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
              );
            },
          ),
          if (photoUrls.length > 1)
            Positioned(
              right: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${currentIndex + 1} / ${photoUrls.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DetailBadge extends StatelessWidget {
  const _DetailBadge({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foregroundColor),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foregroundColor,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: theme.textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}
