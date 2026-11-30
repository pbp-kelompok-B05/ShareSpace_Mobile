import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/item.dart';
import 'item_card.dart';

/// Lebar minimum (dp) untuk dua kolom dan tiga kolom.
const double _twoColumnsBreakpoint = 600;
const double _threeColumnsBreakpoint = 900;

/// Lebar maksimum isi daftar, supaya kartu tidak terlalu melebar di layar besar.
const double _maxContentWidth = 1200;

/// Jumlah kolom untuk [width] dp: 1 (ponsel), 2, atau 3 (tablet).
int itemColumnsFor(double width) {
  if (width >= _threeColumnsBreakpoint) return 3;
  if (width >= _twoColumnsBreakpoint) return 2;
  return 1;
}

/// Daftar kartu barang yang menyesuaikan jumlah kolom dengan lebar layar.
///
/// Baris disusun manual (bukan GridView) supaya tinggi kartu mengikuti isinya
/// dan tidak overflow saat font membesar: tiap baris memakai `IntrinsicHeight`
/// sehingga kartu satu baris sama tinggi. Baris dibangun lazy oleh ListView.
class ItemsListView extends StatelessWidget {
  const ItemsListView({
    super.key,
    required this.items,
    required this.onTap,
    this.onRefresh,
  });

  final List<Item> items;
  final ValueChanged<Item> onTap;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = itemColumnsFor(constraints.maxWidth);
        final rowCount = (items.length / columns).ceil();
        // Ruang bawah agar tombol "Tambah barang" tidak menutupi kartu terakhir.
        const padding = EdgeInsets.fromLTRB(16, 16, 16, 88);
        final sideInset = math.max(
          0.0,
          (constraints.maxWidth - _maxContentWidth) / 2,
        );

        final list = ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding.copyWith(
            left: padding.left + sideInset,
            right: padding.right + sideInset,
          ),
          itemCount: rowCount,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, row) => _buildRow(row, columns),
        );
        final refresh = onRefresh;
        return refresh == null
            ? list
            : RefreshIndicator(onRefresh: refresh, child: list);
      },
    );
  }

  Widget _buildRow(int row, int columns) {
    // Satu kolom (ponsel): kartu langsung, tanpa Row.
    if (columns == 1) return _card(items[row]);
    final start = row * columns;
    final cells = <Widget>[
      for (var i = 0; i < columns; i++)
        Expanded(
          child: start + i < items.length
              ? _card(items[start + i])
              // Sel kosong menjaga lebar kartu di baris terakhir.
              : const SizedBox.shrink(),
        ),
    ];
    // Jarak antar kolom disisipkan di antara sel.
    final spaced = <Widget>[];
    for (var i = 0; i < cells.length; i++) {
      if (i > 0) spaced.add(const SizedBox(width: 12));
      spaced.add(cells[i]);
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: spaced,
      ),
    );
  }

  Widget _card(Item item) => ItemCard(item: item, onTap: () => onTap(item));
}
