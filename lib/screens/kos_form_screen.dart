import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../core/kos_validators.dart';
import '../core/location_helper.dart';
import '../models/kos.dart';
import '../providers/auth_provider.dart';
import '../providers/kos_list_provider.dart';
import '../providers/owner_kos_provider.dart';
import '../repositories/kos_repository.dart';

const List<String> _kosTypes = <String>['Putra', 'Putri', 'Campur'];
const List<String> _availabilityStatuses = <String>['Tersedia', 'Penuh'];
const List<String> _facilityOptions = <String>[
  'WiFi',
  'AC',
  'Kamar Mandi Dalam',
];

/// Kontrak pemilihan foto lokal agar mudah diuji tanpa galeri perangkat.
typedef PickKosPhotosCallback = Future<List<KosPhotoUpload>> Function(
  int maxRemaining,
);

/// Form tambah atau ubah listing kos milik pemilik kos yang login.
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({
    super.key,
    this.existingKos,
    this.locationHelper,
    this.onPickPhotos,
  });

  final Kos? existingKos;
  final LocationHelper? locationHelper;
  final PickKosPhotosCallback? onPickPhotos;

  bool get isEditMode => existingKos != null;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final ImagePicker _imagePicker = ImagePicker();

  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _distanceController;
  late final TextEditingController _priceController;
  late final TextEditingController _whatsappController;
  late final TextEditingController _latController;
  late final TextEditingController _lngController;

  late String _selectedType;
  late String _selectedStatus;
  late Set<String> _selectedFacilities;
  late List<String> _keptPhotoUrls;
  final List<KosPhotoUpload> _newPhotos = <KosPhotoUpload>[];

  String? _photoError;
  bool _isFetchingLocation = false;

  @override
  void initState() {
    super.initState();
    final kos = widget.existingKos;
    _nameController = TextEditingController(text: kos?.name ?? '');
    _addressController = TextEditingController(text: kos?.address ?? '');
    _distanceController = TextEditingController(
      text: kos != null ? kos.distanceMeters.toString() : '',
    );
    _priceController = TextEditingController(
      text: kos != null ? kos.monthlyPrice.toString() : '',
    );
    _whatsappController =
        TextEditingController(text: kos?.whatsappNumber ?? '');
    _latController = TextEditingController(
      text: kos?.latitude?.toString() ?? '',
    );
    _lngController = TextEditingController(
      text: kos?.longitude?.toString() ?? '',
    );

    _selectedType = kos?.kosType ?? _kosTypes.first;
    _selectedStatus = kos?.availabilityStatus ?? _availabilityStatuses.first;
    _selectedFacilities = (kos?.facilities ?? const <String>[]).toSet();
    _keptPhotoUrls = List<String>.from(kos?.photoUrls ?? const <String>[]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _distanceController.dispose();
    _priceController.dispose();
    _whatsappController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  int get _totalPhotos => _keptPhotoUrls.length + _newPhotos.length;

  Future<void> _pickPhotos() async {
    final remaining = maxKosPhotos - _totalPhotos;
    if (remaining <= 0) {
      setState(() {
        _photoError = 'Maksimal $maxKosPhotos foto per kos.';
      });
      return;
    }

    try {
      final picked = widget.onPickPhotos != null
          ? await widget.onPickPhotos!(remaining)
          : await _pickFromDeviceGallery(remaining);

      if (!mounted || picked.isEmpty) {
        return;
      }

      String? validationMessage;
      final accepted = <KosPhotoUpload>[];
      for (final photo in picked) {
        if (_totalPhotos + accepted.length >= maxKosPhotos) {
          validationMessage ??= 'Maksimal $maxKosPhotos foto per kos.';
          break;
        }
        final fileError = validatePhotoFile(
          fileName: photo.fileName,
          sizeBytes: photo.bytes.length,
        );
        if (fileError != null) {
          validationMessage ??= fileError;
          continue;
        }
        accepted.add(photo);
      }

      setState(() {
        _newPhotos.addAll(accepted);
        _photoError = validationMessage ?? validatePhotoCount(_totalPhotos);
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _photoError = 'Gagal memilih foto dari perangkat.';
        });
      }
    }
  }

  Future<List<KosPhotoUpload>> _pickFromDeviceGallery(int remaining) async {
    final List<XFile> files;
    if (remaining > 1) {
      files = await _imagePicker.pickMultiImage(limit: remaining);
    } else {
      final single = await _imagePicker.pickImage(source: ImageSource.gallery);
      files = single != null ? <XFile>[single] : const <XFile>[];
    }

    final uploads = <KosPhotoUpload>[];
    for (final file in files) {
      final bytes = await file.readAsBytes();
      final name = file.name.isNotEmpty ? file.name : file.path.split('/').last;
      final lower = name.toLowerCase();
      final contentType = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
      uploads.add(
        KosPhotoUpload(
          fileName: name,
          bytes: bytes,
          contentType: contentType,
        ),
      );
    }
    return uploads;
  }

  Future<void> _fetchCurrentLocation() async {
    if (_isFetchingLocation) {
      return;
    }
    setState(() => _isFetchingLocation = true);

    final helper = widget.locationHelper ?? const LocationHelper();
    final result = await helper.getCurrentLocation();

    if (!mounted) {
      return;
    }

    setState(() => _isFetchingLocation = false);

    if (result.isSuccess && result.coordinates != null) {
      _latController.text = result.coordinates!.latitude.toStringAsFixed(6);
      _lngController.text = result.coordinates!.longitude.toStringAsFixed(6);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Koordinat GPS berhasil diambil.')),
        );
    } else if (result.errorMessage != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.errorMessage!)));
    }
  }

  Future<void> _submit() async {
    final formValid = _formKey.currentState!.validate();
    final countError = validatePhotoCount(_totalPhotos);
    setState(() => _photoError = countError);

    if (!formValid || countError != null) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final ownerId = authProvider.profile?.id;
    if (ownerId == null || !authProvider.isPemilikKos) {
      return;
    }

    final ownerKosProvider = context.read<OwnerKosProvider>();
    final kosListProvider = context.read<KosListProvider>();

    final latText = _latController.text.trim();
    final lngText = _lngController.text.trim();
    final double? latitude = latText.isEmpty ? null : double.parse(latText);
    final double? longitude = lngText.isEmpty ? null : double.parse(lngText);
    final facilities = _facilityOptions
        .where(_selectedFacilities.contains)
        .toList();

    final Kos? savedKos;
    if (widget.isEditMode) {
      savedKos = await ownerKosProvider.updateKos(
        existingKos: widget.existingKos!,
        ownerId: ownerId,
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        distanceMeters: int.parse(_distanceController.text.trim()),
        monthlyPrice: int.parse(_priceController.text.trim()),
        kosType: _selectedType,
        facilities: facilities,
        availabilityStatus: _selectedStatus,
        whatsappNumber: _whatsappController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        keptPhotoUrls: _keptPhotoUrls,
        newPhotos: _newPhotos,
      );
    } else {
      savedKos = await ownerKosProvider.createKos(
        ownerId: ownerId,
        name: _nameController.text.trim(),
        address: _addressController.text.trim(),
        distanceMeters: int.parse(_distanceController.text.trim()),
        monthlyPrice: int.parse(_priceController.text.trim()),
        kosType: _selectedType,
        facilities: facilities,
        availabilityStatus: _selectedStatus,
        whatsappNumber: _whatsappController.text.trim(),
        latitude: latitude,
        longitude: longitude,
        newPhotos: _newPhotos,
      );
    }

    if (!mounted || savedKos == null) {
      return;
    }

    kosListProvider.loadKosList();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditMode
                ? 'Data kos berhasil diperbarui.'
                : 'Kos baru berhasil ditambahkan.',
          ),
        ),
      );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final ownerKosProvider = context.watch<OwnerKosProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (!authProvider.isLoggedIn || !authProvider.isPemilikKos) {
      return Scaffold(
        appBar: AppBar(title: const Text('Form Kos')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 56, color: colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  'Akses Ditolak',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hanya akun Pemilik Kos yang dapat menambah atau mengubah kos.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Kos' : 'Tambah Kos'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ownerKosProvider.submitError != null) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        color: colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          ownerKosProvider.submitError!,
                          style: TextStyle(color: colorScheme.onErrorContainer),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
              _buildPhotoSection(theme, colorScheme, ownerKosProvider.isSubmitting),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Nama Kos',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    validateRequiredText(value, fieldName: 'Nama kos'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Alamat Lengkap',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    validateRequiredText(value, fieldName: 'Alamat'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Harga / Bulan (Rp)',
                        hintText: '850000',
                        border: OutlineInputBorder(),
                      ),
                      validator: validateMonthlyPrice,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _distanceController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Jarak Kampus (m)',
                        hintText: '500',
                        border: OutlineInputBorder(),
                      ),
                      validator: validateDistanceMeters,
                    ),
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
              SegmentedButton<String>(
                segments: _kosTypes
                    .map(
                      (type) => ButtonSegment<String>(
                        value: type,
                        label: Text(type),
                      ),
                    )
                    .toList(),
                selected: <String>{_selectedType},
                onSelectionChanged: ownerKosProvider.isSubmitting
                    ? null
                    : (selection) {
                        setState(() => _selectedType = selection.first);
                      },
              ),
              const SizedBox(height: 16),
              Text(
                'Status Ketersediaan',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: _availabilityStatuses
                    .map(
                      (status) => ButtonSegment<String>(
                        value: status,
                        label: Text(status),
                      ),
                    )
                    .toList(),
                selected: <String>{_selectedStatus},
                onSelectionChanged: ownerKosProvider.isSubmitting
                    ? null
                    : (selection) {
                        setState(() => _selectedStatus = selection.first);
                      },
              ),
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
                children: _facilityOptions.map((facility) {
                  return FilterChip(
                    label: Text(facility),
                    selected: _selectedFacilities.contains(facility),
                    onSelected: ownerKosProvider.isSubmitting
                        ? null
                        : (selected) {
                            setState(() {
                              if (selected) {
                                _selectedFacilities.add(facility);
                              } else {
                                _selectedFacilities.remove(facility);
                              }
                            });
                          },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _whatsappController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Nomor WhatsApp Pemilik',
                  hintText: '6281234567890',
                  helperText: 'Format angka diawali 62 tanpa tanda +',
                  border: OutlineInputBorder(),
                ),
                validator: validateWhatsappNumber,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Titik Lokasi GPS (Opsional)',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        _isFetchingLocation || ownerKosProvider.isSubmitting
                            ? null
                            : _fetchCurrentLocation,
                    icon: _isFetchingLocation
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location, size: 18),
                    label: const Text('Ambil Lokasi Saat Ini'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitude',
                        hintText: '-8.1165',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => validateOptionalCoordinates(
                        value,
                        _lngController.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lngController,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitude',
                        hintText: '115.0882',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) => validateOptionalCoordinates(
                        _latController.text,
                        value,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: ownerKosProvider.isSubmitting ? null : _submit,
                child: ownerKosProvider.isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        widget.isEditMode ? 'Simpan Perubahan' : 'Simpan Kos',
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(
    ThemeData theme,
    ColorScheme colorScheme,
    bool isSubmitting,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Foto Kos ($_totalPhotos/$maxKosPhotos)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: isSubmitting || _totalPhotos >= maxKosPhotos
                  ? null
                  : _pickPhotos,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Pilih Foto'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Minimal 1, maksimal 3 foto (JPG/PNG, maks 2 MB per foto).',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        if (_photoError != null) ...[
          const SizedBox(height: 6),
          Text(
            _photoError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
          ),
        ],
        if (_totalPhotos > 0) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                ..._keptPhotoUrls.asMap().entries.map(
                      (entry) => _PhotoThumbnail(
                        onRemove: isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _keptPhotoUrls.removeAt(entry.key);
                                  _photoError =
                                      validatePhotoCount(_totalPhotos);
                                });
                              },
                        child: Image.network(
                          entry.value,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
                    ),
                ..._newPhotos.asMap().entries.map(
                      (entry) => _PhotoThumbnail(
                        onRemove: isSubmitting
                            ? null
                            : () {
                                setState(() {
                                  _newPhotos.removeAt(entry.key);
                                  _photoError =
                                      validatePhotoCount(_totalPhotos);
                                });
                              },
                        child: Image.memory(
                          entry.value.bytes,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.image_outlined),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _PhotoThumbnail extends StatelessWidget {
  const _PhotoThumbnail({
    required this.child,
    required this.onRemove,
  });

  final Widget child;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 92,
      height: 92,
      margin: const EdgeInsets.only(right: 10),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          Positioned(
            top: 4,
            right: 4,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
