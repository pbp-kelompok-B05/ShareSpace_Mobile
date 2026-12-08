import 'dart:async';

import 'package:flutter/material.dart';

import '../data/item_options.dart';
import '../data/item_service.dart';

/// Bilah pencarian + chip kategori + tombol filter lanjutan.
///
/// Widget ini tidak memanggil API. Ia hanya melaporkan `ItemFilter` baru lewat
/// [onChanged]; `ItemsPage` yang menyimpan filter dan memanggil service.
class ItemsFilterBar extends StatefulWidget {
  const ItemsFilterBar({
    super.key,
    required this.filter,
    required this.onChanged,
  });

  /// Jeda setelah ketikan terakhir sebelum search dikirim (debounce).
  static const Duration searchDebounce = Duration(milliseconds: 400);

  /// Batas panjang `q` di backend (`CatalogFilterForm.q`).
  static const int maxQueryLength = 100;

  final ItemFilter filter;
  final ValueChanged<ItemFilter> onChanged;

  @override
  State<ItemsFilterBar> createState() => _ItemsFilterBarState();
}

class _ItemsFilterBarState extends State<ItemsFilterBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.filter.query);
  Timer? _debounce;

  @override
  void didUpdateWidget(ItemsFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sinkronkan teks hanya jika filter diubah dari luar (mis. "Reset filter").
    // Perubahan chip tidak menyentuh teks yang sedang diketik.
    if (widget.filter.query != oldWidget.filter.query &&
        widget.filter.query != _controller.text.trim()) {
      _debounce?.cancel();
      _controller.text = widget.filter.query;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(ItemsFilterBar.searchDebounce, _submitQuery);
  }

  void _submitQuery() {
    _debounce?.cancel();
    final query = _controller.text.trim();
    if (query == widget.filter.query) return;
    widget.onChanged(widget.filter.copyWith(query: query));
  }

  void _clearQuery() {
    _debounce?.cancel();
    _controller.clear();
    if (widget.filter.query.isNotEmpty) {
      widget.onChanged(widget.filter.copyWith(query: ''));
    }
  }

  Future<void> _openSheet() async {
    final result = await showModalBottomSheet<ItemFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _FilterSheet(initial: widget.filter),
    );
    if (result != null) widget.onChanged(result);
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: ItemsFilterBar.maxQueryLength,
                  // Sembunyikan penghitung karakter; batas tetap berlaku.
                  buildCounter: (_,
                          {required currentLength,
                          required isFocused,
                          maxLength}) =>
                      null,
                  textInputAction: TextInputAction.search,
                  onChanged: _onQueryChanged,
                  onSubmitted: (_) => _submitQuery(),
                  decoration: InputDecoration(
                    hintText: 'Cari barang…',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _controller,
                      builder: (_, value, _) => value.text.isEmpty
                          ? const SizedBox.shrink()
                          : IconButton(
                              tooltip: 'Hapus pencarian',
                              icon: const Icon(Icons.close),
                              onPressed: _clearQuery,
                            ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Filter',
                onPressed: _openSheet,
                icon: Badge(
                  isLabelVisible: filter.sheetActiveCount > 0,
                  label: Text('${filter.sheetActiveCount}'),
                  child: const Icon(Icons.tune),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 52,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              _CategoryChip(
                label: 'Semua',
                selected: filter.category.isEmpty,
                onSelected: () =>
                    widget.onChanged(filter.copyWith(category: '')),
              ),
              for (final option in categoryOptions)
                _CategoryChip(
                  label: option.label,
                  selected: filter.category == option.value,
                  onSelected: () => widget
                      .onChanged(filter.copyWith(category: option.value)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onSelected(),
      ),
    );
  }
}

/// Bottom sheet: kondisi, ketersediaan, urutan. Menyimpan draf sendiri dan
/// baru mengembalikan `ItemFilter` saat "Terapkan" ditekan.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final ItemFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _condition = widget.initial.condition;
  late bool _availableOnly = widget.initial.availableOnly;
  late String _sort = widget.initial.sort;

  void _reset() => setState(() {
        _condition = '';
        _availableOnly = false;
        _sort = defaultSort;
      });

  @override
  Widget build(BuildContext context) {
    // Padding mengikuti keyboard; konten bisa di-scroll di layar pendek.
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Filter', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _condition,
            decoration: const InputDecoration(labelText: 'Kondisi'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Semua Kondisi')),
              for (final o in conditionOptions)
                DropdownMenuItem(value: o.value, child: Text(o.label)),
            ],
            onChanged: (v) => setState(() => _condition = v ?? ''),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Hanya yang tersedia'),
            value: _availableOnly,
            onChanged: (v) => setState(() => _availableOnly = v),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _sort,
            decoration: const InputDecoration(labelText: 'Urutkan'),
            items: [
              for (final o in sortOptions)
                DropdownMenuItem(value: o.value, child: Text(o.label)),
            ],
            onChanged: (v) => setState(() => _sort = v ?? defaultSort),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _reset,
                  child: const Text('Reset'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(
                    context,
                    widget.initial.copyWith(
                      condition: _condition,
                      availableOnly: _availableOnly,
                      sort: _sort,
                    ),
                  ),
                  child: const Text('Terapkan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
