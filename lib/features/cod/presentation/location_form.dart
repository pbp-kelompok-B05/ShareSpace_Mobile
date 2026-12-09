import 'package:flutter/material.dart';

import '../models/cod_location.dart';

/// Form tambah atau ubah lokasi COD.
/// Mendukung sinkronisasi koordinat dari peta maupun draf lokasi dari hasil pencarian Place.
class LocationForm extends StatefulWidget {
  const LocationForm({
    super.key,
    this.initialLocation,
    this.pickedLatitude,
    this.pickedLongitude,
    this.isSubmitting = false,
    this.externalFieldErrors = const {},
    required this.onSubmit,
    this.onCancel,
    this.onCoordinatesChanged,
  });

  /// Jika memiliki `id` tidak kosong, form berada dalam mode edit.
  /// Jika `id` kosong (misalnya dari `Place.toCodLocation()`), form tetap mode tambah
  /// dengan data awal terisi.
  final CodLocation? initialLocation;

  final double? pickedLatitude;
  final double? pickedLongitude;
  final bool isSubmitting;
  final Map<String, List<String>> externalFieldErrors;

  final ValueChanged<CodLocation> onSubmit;
  final VoidCallback? onCancel;
  final void Function(double? latitude, double? longitude)?
  onCoordinatesChanged;

  @override
  State<LocationForm> createState() => _LocationFormState();
}

class _LocationFormState extends State<LocationForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _latController;
  late final TextEditingController _lonController;
  late final TextEditingController _notesController;

  bool get _isEditing =>
      widget.initialLocation != null && widget.initialLocation!.id.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final loc = widget.initialLocation;
    _nameController = TextEditingController(text: loc?.name ?? '');
    _addressController = TextEditingController(text: loc?.address ?? '');

    final initialLat = widget.pickedLatitude ?? loc?.latitude;
    final initialLon = widget.pickedLongitude ?? loc?.longitude;

    _latController = TextEditingController(
      text: initialLat != null ? initialLat.toStringAsFixed(6) : '',
    );
    _lonController = TextEditingController(
      text: initialLon != null ? initialLon.toStringAsFixed(6) : '',
    );
    _notesController = TextEditingController(text: loc?.notes ?? '');
  }

  @override
  void didUpdateWidget(covariant LocationForm oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.initialLocation != oldWidget.initialLocation) {
      final loc = widget.initialLocation;
      _nameController.text = loc?.name ?? '';
      _addressController.text = loc?.address ?? '';
      _notesController.text = loc?.notes ?? '';

      final lat = widget.pickedLatitude ?? loc?.latitude;
      final lon = widget.pickedLongitude ?? loc?.longitude;
      _latController.text = lat != null ? lat.toStringAsFixed(6) : '';
      _lonController.text = lon != null ? lon.toStringAsFixed(6) : '';
    } else {
      final latChanged =
          widget.pickedLatitude != oldWidget.pickedLatitude &&
          widget.pickedLatitude != null;
      final lonChanged =
          widget.pickedLongitude != oldWidget.pickedLongitude &&
          widget.pickedLongitude != null;

      if (latChanged) {
        _latController.text = widget.pickedLatitude!.toStringAsFixed(6);
      }
      if (lonChanged) {
        _lonController.text = widget.pickedLongitude!.toStringAsFixed(6);
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latController.dispose();
    _lonController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _notifyCoordinateInput() {
    final lat = double.tryParse(
      _latController.text.trim().replaceAll(',', '.'),
    );
    final lon = double.tryParse(
      _lonController.text.trim().replaceAll(',', '.'),
    );
    widget.onCoordinatesChanged?.call(lat, lon);
  }

  String? _validateLatitude(String? value) {
    final raw = (value ?? '').trim().replaceAll(',', '.');
    if (raw.isEmpty) return 'Latitude wajib diisi.';
    final parsed = double.tryParse(raw);
    if (parsed == null) return 'Latitude harus berupa angka.';
    if (parsed < -90 || parsed > 90) {
      return 'Latitude harus berada di antara -90 dan 90.';
    }
    return null;
  }

  String? _validateLongitude(String? value) {
    final raw = (value ?? '').trim().replaceAll(',', '.');
    if (raw.isEmpty) return 'Longitude wajib diisi.';
    final parsed = double.tryParse(raw);
    if (parsed == null) return 'Longitude harus berupa angka.';
    if (parsed < -180 || parsed > 180) {
      return 'Longitude harus berada di antara -180 dan 180.';
    }
    return null;
  }

  String? _externalErrorFor(String field) {
    final errors = widget.externalFieldErrors[field];
    if (errors == null || errors.isEmpty) return null;
    return errors.first;
  }

  void _submit() {
    if (widget.isSubmitting) return;
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final lat = double.parse(_latController.text.trim().replaceAll(',', '.'));
    final lon = double.parse(_lonController.text.trim().replaceAll(',', '.'));

    final base = widget.initialLocation;
    final result = CodLocation(
      id: _isEditing ? base!.id : '',
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      latitude: lat,
      longitude: lon,
      notes: _notesController.text.trim(),
      createdBy: _isEditing ? base!.createdBy : null,
      createdAt: _isEditing ? base!.createdAt : null,
      updatedAt: _isEditing ? base!.updatedAt : null,
    );

    widget.onSubmit(result);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Lokasi COD' : 'Tambah Lokasi COD',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    'Ketuk peta untuk isi koordinat',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nameController,
                enabled: !widget.isSubmitting,
                decoration: InputDecoration(
                  labelText: 'Nama Lokasi *',
                  hintText: 'Contoh: Perpustakaan Pusat UI',
                  errorText: _externalErrorFor('name'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nama lokasi wajib diisi.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                enabled: !widget.isSubmitting,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Alamat',
                  hintText: 'Alamat lengkap atau patokan lokasi',
                  errorText: _externalErrorFor('address'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _latController,
                      enabled: !widget.isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      onChanged: (_) => _notifyCoordinateInput(),
                      decoration: InputDecoration(
                        labelText: 'Latitude *',
                        hintText: '-6.362233',
                        errorText: _externalErrorFor('latitude'),
                        border: const OutlineInputBorder(),
                      ),
                      validator: _validateLatitude,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _lonController,
                      enabled: !widget.isSubmitting,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      onChanged: (_) => _notifyCoordinateInput(),
                      decoration: InputDecoration(
                        labelText: 'Longitude *',
                        hintText: '106.829469',
                        errorText: _externalErrorFor('longitude'),
                        border: const OutlineInputBorder(),
                      ),
                      validator: _validateLongitude,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                enabled: !widget.isSubmitting,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Contoh: Dekat pintu masuk utama',
                  errorText: _externalErrorFor('notes'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (widget.onCancel != null) ...[
                    OutlinedButton(
                      onPressed: widget.isSubmitting ? null : widget.onCancel,
                      child: const Text('Batal'),
                    ),
                    const SizedBox(width: 10),
                  ],
                  FilledButton.icon(
                    onPressed: widget.isSubmitting ? null : _submit,
                    icon: widget.isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      widget.isSubmitting ? 'Menyimpan...' : 'Simpan Lokasi',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
