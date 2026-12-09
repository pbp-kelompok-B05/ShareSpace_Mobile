import 'package:flutter/material.dart';

import '../models/place.dart';

class PlaceSearchQuery {
  const PlaceSearchQuery({
    required this.kind,
    required this.radiusMeters,
    this.keyword = '',
  });

  final String kind;
  final int radiusMeters;
  final String keyword;
}

/// Panel pencarian rekomendasi titik COD berdasarkan Jenis Lokasi, Radius,
/// dan kata kunci Nama Lokasi (opsional).
class PlaceSearchPanel extends StatefulWidget {
  const PlaceSearchPanel({
    super.key,
    this.initialKind = 'all',
    this.initialRadiusMeters = 1000,
    this.initialKeyword = '',
    this.isSearching = false,
    required this.onSearch,
  });

  final String initialKind;
  final int initialRadiusMeters;
  final String initialKeyword;
  final bool isSearching;
  final ValueChanged<PlaceSearchQuery> onSearch;

  @override
  State<PlaceSearchPanel> createState() => _PlaceSearchPanelState();
}

class _PlaceSearchPanelState extends State<PlaceSearchPanel> {
  static const List<int> _radiusOptions = [500, 1000, 2000, 5000];

  late String _selectedKind;
  late int _selectedRadius;
  late final TextEditingController _keywordController;

  @override
  void initState() {
    super.initState();
    _selectedKind = widget.initialKind;
    _selectedRadius = _radiusOptions.contains(widget.initialRadiusMeters)
        ? widget.initialRadiusMeters
        : 1000;
    _keywordController = TextEditingController(text: widget.initialKeyword);
  }

  @override
  void dispose() {
    _keywordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.isSearching) return;
    widget.onSearch(
      PlaceSearchQuery(
        kind: _selectedKind,
        radiusMeters: _selectedRadius,
        keyword: _keywordController.text.trim(),
      ),
    );
  }

  String _formatRadiusLabel(int meters) {
    if (meters < 1000) return '$meters meter';
    final km = meters / 1000;
    return km == km.roundToDouble()
        ? '${km.toInt()} kilometer'
        : '${km.toStringAsFixed(1)} kilometer';
  }

  @override
  Widget build(BuildContext context) {
    final kindEntries = <DropdownMenuItem<String>>[
      const DropdownMenuItem(value: 'all', child: Text('Semua Lokasi')),
      ...Place.kindLabels.entries.map(
        (entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value)),
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cari Rekomendasi Titik COD',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _selectedKind,
              decoration: const InputDecoration(labelText: 'Jenis Lokasi'),
              items: kindEntries,
              onChanged: widget.isSearching
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedKind = value);
                      }
                    },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _selectedRadius,
              decoration: const InputDecoration(labelText: 'Radius Pencarian'),
              items: _radiusOptions
                  .map(
                    (r) => DropdownMenuItem(
                      value: r,
                      child: Text(_formatRadiusLabel(r)),
                    ),
                  )
                  .toList(),
              onChanged: widget.isSearching
                  ? null
                  : (value) {
                      if (value != null) {
                        setState(() => _selectedRadius = value);
                      }
                    },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keywordController,
              enabled: !widget.isSearching,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _submit(),
              decoration: const InputDecoration(
                labelText: 'Nama Lokasi (opsional)',
                hintText: 'Contoh: Perpustakaan',
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: widget.isSearching ? null : _submit,
                icon: widget.isSearching
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: Text(widget.isSearching ? 'Mencari...' : 'Cari Lokasi'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
