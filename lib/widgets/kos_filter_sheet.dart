import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repositories/kos_repository.dart';

const List<String> _kosTypeOptions = <String>['Putra', 'Putri', 'Campur'];
const List<String> _basicFacilityOptions = <String>[
  'WiFi',
  'AC',
  'Kamar Mandi Dalam',
];

/// Membuka bottom sheet untuk mengatur filter dan pengurutan daftar kos.
Future<KosFilter?> showKosFilterSheet(
  BuildContext context, {
  required KosFilter initialFilter,
}) {
  return showModalBottomSheet<KosFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => KosFilterSheet(initialFilter: initialFilter),
  );
}

/// Form filter tipe kos, rentang harga, fasilitas dasar, dan pengurutan.
class KosFilterSheet extends StatefulWidget {
  const KosFilterSheet({
    super.key,
    required this.initialFilter,
  });

  final KosFilter initialFilter;

  @override
  State<KosFilterSheet> createState() => _KosFilterSheetState();
}

class _KosFilterSheetState extends State<KosFilterSheet> {
  late String? _selectedType;
  late Set<String> _selectedFacilities;
  late KosSortOption _selectedSort;
  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialFilter.kosType;
    _selectedFacilities = widget.initialFilter.facilities.toSet();
    _selectedSort = widget.initialFilter.sortBy;
    _minPriceController = TextEditingController(
      text: widget.initialFilter.minPrice?.toString() ?? '',
    );
    _maxPriceController = TextEditingController(
      text: widget.initialFilter.maxPrice?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _resetInSheet() {
    setState(() {
      _selectedType = null;
      _selectedFacilities.clear();
      _selectedSort = KosSortOption.newest;
      _minPriceController.clear();
      _maxPriceController.clear();
      _priceError = null;
    });
  }

  void _apply() {
    final minText = _minPriceController.text.trim();
    final maxText = _maxPriceController.text.trim();
    final minPrice = minText.isEmpty ? null : int.tryParse(minText);
    final maxPrice = maxText.isEmpty ? null : int.tryParse(maxText);

    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      setState(() {
        _priceError = 'Harga minimum tidak boleh melebihi harga maksimum.';
      });
      return;
    }

    Navigator.of(context).pop(
      KosFilter(
        keyword: widget.initialFilter.keyword,
        kosType: _selectedType,
        minPrice: minPrice,
        maxPrice: maxPrice,
        facilities: _basicFacilityOptions
            .where(_selectedFacilities.contains)
            .toList(),
        sortBy: _selectedSort,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Filter & Urutkan Kos',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: _resetInSheet,
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Urutkan',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Terbaru'),
                selected: _selectedSort == KosSortOption.newest,
                onSelected: (_) {
                  setState(() => _selectedSort = KosSortOption.newest);
                },
              ),
              ChoiceChip(
                label: const Text('Harga Termurah'),
                selected: _selectedSort == KosSortOption.cheapest,
                onSelected: (_) {
                  setState(() => _selectedSort = KosSortOption.cheapest);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Tipe Kos',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Semua'),
                selected: _selectedType == null,
                onSelected: (_) {
                  setState(() => _selectedType = null);
                },
              ),
              ..._kosTypeOptions.map(
                (type) => ChoiceChip(
                  label: Text(type),
                  selected: _selectedType == type,
                  onSelected: (selected) {
                    setState(() => _selectedType = selected ? type : null);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Rentang Harga per Bulan (Rp)',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minPriceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Minimum',
                    hintText: '500000',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _maxPriceController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Maksimum',
                    hintText: '1500000',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          if (_priceError != null) ...[
            const SizedBox(height: 6),
            Text(
              _priceError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Fasilitas Dasar',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _basicFacilityOptions.map((facility) {
              final selected = _selectedFacilities.contains(facility);
              return FilterChip(
                label: Text(facility),
                selected: selected,
                onSelected: (value) {
                  setState(() {
                    if (value) {
                      _selectedFacilities.add(facility);
                    } else {
                      _selectedFacilities.remove(facility);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _apply,
              child: const Text('Terapkan Filter'),
            ),
          ),
        ],
      ),
    );
  }
}
