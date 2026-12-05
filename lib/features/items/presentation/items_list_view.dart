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
class ItemsListView extends StatefulWidget {
  const ItemsListView({
    super.key,
    required this.items,
    required this.onTap,
    this.onRefresh,
    this.confirmDismiss,
    this.onDismissed,
  });

  final List<Item> items;
  final ValueChanged<Item> onTap;
  final Future<void> Function()? onRefresh;

  /// Konfirmasi sebelum kartu dihapus lewat geser (mis. dialog konfirmasi).
  final Future<bool> Function(Item item)? confirmDismiss;

  /// Dipanggil setelah kartu digeser dan dikonfirmasi (untuk hapus optimistis).
  /// Hanya berlaku pada barang yang tersedia (`isAvailable`).
  final ValueChanged<Item>? onDismissed;

  @override
  State<ItemsListView> createState() => _ItemsListViewState();
}

class _ItemsListViewState extends State<ItemsListView>
    with SingleTickerProviderStateMixin {
  /// Hanya kartu pertama yang dianimasikan; sisanya langsung tampil.
  static const _animatedCount = 8;
  static const _stagger = Duration(milliseconds: 60);
  static const _itemDuration = Duration(milliseconds: 320);

  // Satu controller untuk seluruh daftar; tiap kartu memakai bagian
  // (Interval) berbeda sehingga muncul bergantian.
  late final AnimationController _controller = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    _play();
  }

  @override
  void didUpdateWidget(ItemsListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Daftar baru (muat ulang atau filter berubah): mainkan animasi lagi.
    if (!identical(oldWidget.items, widget.items)) _play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _play() {
    final animated = math.min(widget.items.length, _animatedCount);
    _controller.duration = _itemDuration + _stagger * math.max(0, animated - 1);
    _controller.forward(from: 0);
  }

  /// Bungkus [card] dengan fade dan geser naik, tertunda menurut [index].
  Widget _reveal(int index, Widget card) {
    if (index >= _animatedCount) return card;
    final total = _controller.duration!.inMilliseconds;
    final begin = _stagger.inMilliseconds * index / total;
    final end = math.min(1.0, begin + _itemDuration.inMilliseconds / total);
    final curve = Interval(begin, end, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: _controller,
      child: card,
      builder: (context, child) {
        final t = curve.transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    // Hormati pengaturan "kurangi animasi" di sistem.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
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
          itemBuilder: (_, row) => _buildRow(row, columns, reduceMotion),
        );
        final refresh = widget.onRefresh;
        return refresh == null
            ? list
            : RefreshIndicator(onRefresh: refresh, child: list);
      },
    );
  }

  Widget _buildRow(int row, int columns, bool reduceMotion) {
    final items = widget.items;
    // Satu kolom (ponsel): kartu langsung, tanpa Row.
    if (columns == 1) return _card(row, reduceMotion);
    final start = row * columns;
    final cells = <Widget>[
      for (var i = 0; i < columns; i++)
        Expanded(
          child: start + i < items.length
              ? _card(start + i, reduceMotion)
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

  Widget _card(int index, bool reduceMotion) {
    final item = widget.items[index];
    Widget card = ItemCard(item: item, onTap: () => widget.onTap(item));
    final onDismissed = widget.onDismissed;
    if (onDismissed != null && item.isAvailable) {
      card = Dismissible(
        key: ValueKey('item-dismiss-${item.id}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) =>
            widget.confirmDismiss?.call(item) ?? Future.value(true),
        onDismissed: (_) => onDismissed(item),
        background: _buildDismissBackground(context),
        child: card,
      );
    }
    return reduceMotion ? card : _reveal(index, card);
  }

  Widget _buildDismissBackground(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.delete_outline, color: scheme.onErrorContainer),
          const SizedBox(width: 6),
          Text(
            'Hapus',
            style: TextStyle(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
