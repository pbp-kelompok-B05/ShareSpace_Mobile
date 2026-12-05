import 'package:flutter/material.dart';

import '../data/item.dart';
import '../data/item_service.dart';
import 'item_detail_page.dart';
import 'item_form_page.dart';
import 'items_filter_bar.dart';
import 'items_list_view.dart';

/// Daftar yang ditampilkan: seluruh katalog atau hanya barang milik sendiri.
enum ItemsScope { all, mine }

/// Halaman Katalog (Modul 2): daftar barang dari web service Django.
///
/// StatefulWidget menyimpan filter aktif dan `Future` hasil pemanggilan API;
/// `FutureBuilder` membangun ulang tampilan sesuai keadaan Future (loading,
/// error, data). Saat filter berubah, `_future` diganti dan FutureBuilder
/// otomatis mengabaikan Future lama, jadi respons yang datang terlambat tidak
/// menimpa hasil terbaru.
class ItemsPage extends StatefulWidget {
  const ItemsPage({
    super.key,
    this.service,
    this.currentUserId,
    this.isStaff = false,
    this.onLoginTap,
  });

  /// Dapat disuntikkan agar test memakai HTTP client palsu.
  final ItemService? service;

  /// ID pengguna yang sedang login, diteruskan ke halaman detail untuk
  /// menyembunyikan aksi edit/hapus bagi non-pemilik.
  final int? currentUserId;

  /// True bila pengguna yang login berstatus admin/staff.
  final bool isStaff;

  /// Aksi opsional menuju halaman login (Modul 1) dari tampilan belum login.
  final VoidCallback? onLoginTap;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  late final ItemService _service = widget.service ?? ItemService();
  ItemFilter _filter = const ItemFilter();
  ItemsScope _scope = ItemsScope.all;
  late Future<List<Item>> _future = _load(_filter);

  @override
  void dispose() {
    // Hanya tutup client yang dibuat sendiri.
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  /// Panggil API. `ignore()` mencegah error dilaporkan sebagai unhandled bila
  /// Future gagal sebelum FutureBuilder berlangganan (mis. koneksi langsung
  /// ditolak); FutureBuilder tetap menerima error-nya.
  Future<List<Item>> _load(ItemFilter filter) =>
      (_scope == ItemsScope.mine
            ? _service.fetchMyItems(filter)
            : _service.fetchItems(filter))
        ..ignore();

  /// Pindah antara katalog dan Barang Saya; filter dan pencarian dipertahankan.
  void _setScope(ItemsScope scope) {
    if (scope == _scope) return;
    _scope = scope;
    _apply(_filter);
  }

  /// Terapkan filter baru dan muat ulang daftar dari server.
  void _apply(ItemFilter filter) {
    final next = _load(filter);
    // Block body: callback setState tidak boleh mengembalikan Future.
    setState(() {
      _filter = filter;
      _future = next;
    });
  }

  void _reload() => _apply(_filter);

  void _openDetail(Item item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailPage(
          item: item,
          service: _service,
          // Barang diubah dari halaman detail: segarkan daftar di belakangnya.
          onChanged: _reload,
          onDeleted: _onDeleted,
          currentUserId: widget.currentUserId,
          isStaff: widget.isStaff,
        ),
      ),
    );
  }

  /// Barang dihapus dari halaman detail: segarkan daftar dan beri tahu user.
  void _onDeleted(Item item) {
    _reload();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Barang "${item.name}" dihapus.')));
  }

  /// Buka form tambah barang; muat ulang daftar bila berhasil disimpan.
  Future<void> _addItem() async {
    final saved = await Navigator.of(context).push<Item>(
      MaterialPageRoute(builder: (_) => ItemFormPage(service: _service)),
    );
    if (saved == null || !mounted) return;
    _reload();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Barang "${saved.name}" ditambahkan.')),
      );
  }

  Future<void> _refresh() async {
    final next = _load(_filter);
    setState(() {
      _future = next;
    });
    try {
      await next;
    } on ApiException {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        tooltip: 'Tambah barang',
        icon: const Icon(Icons.add),
        label: const Text('Tambah barang'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: SegmentedButton<ItemsScope>(
              expandedInsets: EdgeInsets.zero,
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ItemsScope.all,
                  icon: Icon(Icons.storefront_outlined),
                  label: Text('Katalog'),
                ),
                ButtonSegment(
                  value: ItemsScope.mine,
                  icon: Icon(Icons.person_outline),
                  label: Text('Barang Saya'),
                ),
              ],
              selected: {_scope},
              onSelectionChanged: (selected) => _setScope(selected.first),
            ),
          ),
          ItemsFilterBar(filter: _filter, onChanged: _apply),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    return FutureBuilder<List<Item>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          final error = snapshot.error;
          // Barang Saya butuh login; pesannya berbeda dari gangguan jaringan.
          if (error is ApiException && error.loginRequired) {
            final onLogin = widget.onLoginTap;
            return _MessageView(
              icon: Icons.lock_outline,
              message: 'Masuk terlebih dahulu untuk melihat barang milikmu.',
              actionLabel: onLogin != null ? 'Masuk' : 'Coba lagi',
              onAction: onLogin ?? _reload,
              secondaryActionLabel: onLogin != null ? 'Coba lagi' : null,
              onSecondaryAction: onLogin != null ? _reload : null,
            );
          }
          return _MessageView(
            icon: Icons.cloud_off,
            message: error is ApiException
                ? error.message
                : 'Terjadi kesalahan tak terduga.',
            actionLabel: 'Coba lagi',
            onAction: _reload,
          );
        }
        final items = snapshot.data ?? const <Item>[];
        if (items.isEmpty) {
          // Hasil kosong karena filter berbeda dari katalog yang memang kosong.
          return _filter.isFiltered
              ? _MessageView(
                  icon: Icons.search_off,
                  message: 'Tidak ada barang yang cocok dengan filter.',
                  actionLabel: 'Reset filter',
                  onAction: () => _apply(const ItemFilter()),
                )
              : _scope == ItemsScope.mine
              ? _MessageView(
                  icon: Icons.inventory_2_outlined,
                  message: 'Kamu belum memiliki barang.',
                  actionLabel: 'Tambah barang',
                  onAction: _addItem,
                )
              : _MessageView(
                  icon: Icons.inventory_2_outlined,
                  message: 'Belum ada barang di katalog.',
                  actionLabel: 'Muat ulang',
                  onAction: _reload,
                );
        }
        return ItemsListView(
          items: items,
          onTap: _openDetail,
          onRefresh: _refresh,
        );
      },
    );
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
  });

  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Scroll agar aman dari overflow di layar pendek atau saat font membesar.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: scheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilledButton(onPressed: onAction, child: Text(actionLabel)),
                if (secondaryActionLabel != null && onSecondaryAction != null)
                  OutlinedButton(
                    onPressed: onSecondaryAction,
                    child: Text(secondaryActionLabel!),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
