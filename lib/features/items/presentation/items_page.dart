import 'package:flutter/material.dart';

import '../data/item.dart';
import '../data/item_cache.dart';
import '../data/item_service.dart';
import 'item_detail_page.dart';
import 'item_form_page.dart';
import 'items_filter_bar.dart';
import 'items_list_view.dart';

/// Daftar yang ditampilkan: seluruh katalog atau hanya barang milik sendiri.
enum ItemsScope { all, mine }

/// Halaman Katalog (Modul 2): daftar barang dari web service Django.
///
/// StatefulWidget menyimpan filter aktif, daftar terakhir, dan token request.
/// Saat filter berubah, token bertambah sehingga respons yang datang terlambat
/// tidak menimpa hasil terbaru. Pembaruan edit/tambah/hapus diterapkan secara
/// optimistis di daftar agar UI responsif tanpa kedipan loading penuh.
class ItemsPage extends StatefulWidget {
  const ItemsPage({
    super.key,
    this.service,
    this.cache,
    this.currentUserId,
    this.currentUsername,
    this.isAuthenticated = true,
    this.isStaff = false,
    this.onLoginTap,
  });

  /// Dapat disuntikkan agar test memakai HTTP client palsu.
  final ItemService? service;

  /// Cache memori opsional untuk menyimpan daftar terakhir saat offline.
  final ItemCache? cache;

  /// ID pengguna yang sedang login, diteruskan ke halaman detail untuk
  /// menyembunyikan aksi edit/hapus bagi non-pemilik.
  final int? currentUserId;

  /// Username pengguna yang sedang login, cadangan pengecekan pemilik saat
  /// [currentUserId] belum tersedia.
  final String? currentUsername;

  /// False bila pengguna dipastikan belum login (tamu). Default true bila
  /// status autentikasi belum disuntikkan.
  final bool isAuthenticated;

  /// True bila pengguna yang login berstatus admin/staff.
  final bool isStaff;

  /// Aksi opsional menuju halaman login (Modul 1) dari tampilan belum login.
  final VoidCallback? onLoginTap;

  @override
  State<ItemsPage> createState() => _ItemsPageState();
}

class _ItemsPageState extends State<ItemsPage> {
  late final ItemService _service = widget.service ?? ItemService();
  late final ItemCache _cache = widget.cache ?? ItemCache();
  ItemFilter _filter = const ItemFilter();
  ItemsScope _scope = ItemsScope.all;
  List<Item>? _items;
  Object? _error;
  String? _offlineNotice;
  bool _loading = true;
  int _requestToken = 0;

  @override
  void initState() {
    super.initState();
    _fetch(_filter);
  }

  @override
  void didUpdateWidget(covariant ItemsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final authChanged = oldWidget.isAuthenticated != widget.isAuthenticated ||
        oldWidget.currentUserId != widget.currentUserId ||
        oldWidget.currentUsername != widget.currentUsername;
    if (authChanged) {
      _cache.clear();
      if (_scope == ItemsScope.mine) {
        _fetch(_filter);
      }
    }
  }

  @override
  void dispose() {
    // Hanya tutup client yang dibuat sendiri.
    if (widget.service == null) _service.dispose();
    super.dispose();
  }

  /// Muat daftar dari server. Token request memastikan respons yang datang
  /// terlambat (mis. saat filter/tab sudah berpindah) diabaikan.
  Future<void> _fetch(
    ItemFilter filter, {
    bool showLoading = true,
  }) async {
    final token = ++_requestToken;
    final scope = _scope;
    if (showLoading) {
      setState(() {
        _filter = filter;
        _loading = true;
        _error = null;
        _offlineNotice = null;
        _items = null;
      });
    }
    try {
      final result = await (scope == ItemsScope.mine
          ? _service.fetchMyItems(filter)
          : _service.fetchItems(filter));
      if (!mounted || token != _requestToken) return;
      _cache.put(scope.name, filter, result);
      setState(() {
        _items = result;
        _loading = false;
        _error = null;
        _offlineNotice = null;
      });
    } on Object catch (e) {
      if (!mounted || token != _requestToken) return;
      final isLoginError = e is ApiException && e.loginRequired;
      final cached = isLoginError ? null : _cache.get(scope.name, filter);
      if (cached != null) {
        setState(() {
          _items = cached;
          _loading = false;
          _error = null;
          _offlineNotice = e is ApiException
              ? e.message
              : 'Terjadi kesalahan tak terduga.';
        });
        return;
      }
      if (showLoading || _items == null) {
        setState(() {
          _error = e;
          _loading = false;
          _offlineNotice = null;
        });
      }
    }
  }

  /// Pindah antara katalog dan Barang Saya; filter dan pencarian dipertahankan.
  void _setScope(ItemsScope scope) {
    if (scope == _scope) return;
    _scope = scope;
    _fetch(_filter);
  }

  /// Terapkan filter baru dan muat ulang daftar dari server.
  void _apply(ItemFilter filter) => _fetch(filter);

  void _reload() => _fetch(_filter);

  void _syncInBackground() => _fetch(_filter, showLoading: false);

  void _openDetail(Item item) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ItemDetailPage(
          item: item,
          service: _service,
          // 404 saat hapus di detail: muat ulang daftar di belakangnya.
          onChanged: _syncInBackground,
          // Edit berhasil: ganti item di daftar langsung tanpa spinner penuh.
          onUpdated: _onUpdated,
          onDeleted: _onDeleted,
          currentUserId: widget.currentUserId,
          currentUsername: widget.currentUsername,
          isAuthenticated: widget.isAuthenticated,
          isStaff: widget.isStaff,
        ),
      ),
    );
  }

  /// Pembaruan langsung di memori setelah edit dari halaman detail.
  void _onUpdated(Item updated) {
    _cache.clear();
    final current = _items;
    if (current != null) {
      final index = current.indexWhere((e) => e.id == updated.id);
      if (index != -1) {
        setState(() {
          final next = List<Item>.of(current);
          next[index] = updated;
          _items = next;
        });
      }
    }
  }

  /// Barang dihapus dari halaman detail: hapus langsung dari daftar lalu
  /// sinkronkan di latar belakang.
  void _onDeleted(Item item) {
    _cache.clear();
    final current = _items;
    if (current != null) {
      setState(() {
        _items = current.where((e) => e.id != item.id).toList();
      });
    }
    _syncInBackground();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Barang "${item.name}" dihapus.')));
  }

  Future<bool> _confirmQuickDelete(Item item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('Barang "${item.name}" akan dihapus dari katalog.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Hapus optimistis dari geser kartu di tab Barang Saya: kartu langsung
  /// hilang, lalu request DELETE dikirim; jika server menolak, kartu
  /// dikembalikan ke posisi semula (rollback) beserta pesan error.
  Future<void> _optimisticDelete(Item item) async {
    final current = _items;
    if (current == null) return;
    final originalIndex = current.indexWhere((e) => e.id == item.id);
    if (originalIndex == -1) return;
    final scopeAtStart = _scope;
    final filterAtStart = _filter;

    setState(() {
      _items = current.where((e) => e.id != item.id).toList();
    });

    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.deleteItem(item.id);
      if (!mounted) return;
      _cache.clear();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Barang "${item.name}" dihapus.')),
        );
      _syncInBackground();
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 404) {
        _cache.clear();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Barang ini sudah tidak ada.')),
          );
        _syncInBackground();
        return;
      }
      // Rollback: kembalikan barang ke posisi semula jika masih di tampilan sama.
      if (_scope == scopeAtStart && _filter == filterAtStart && _items != null) {
        setState(() {
          final restored = List<Item>.of(_items!);
          if (!restored.any((existing) => existing.id == item.id)) {
            final insertAt = originalIndex.clamp(0, restored.length);
            restored.insert(insertAt, item);
          }
          _items = restored;
        });
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Gagal menghapus "${item.name}": ${e.message}')),
        );
    }
  }

  /// Buka form tambah barang; sisipkan langsung bila tanpa filter, lalu
  /// sinkronkan dengan server. Tamu yang belum login diarahkan ke halaman login.
  Future<void> _addItem() async {
    if (!widget.isAuthenticated && widget.onLoginTap != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Masuk terlebih dahulu untuk menambahkan barang.'),
          ),
        );
      widget.onLoginTap!();
      return;
    }
    final saved = await Navigator.of(context).push<Item>(
      MaterialPageRoute(builder: (_) => ItemFormPage(service: _service)),
    );
    if (saved == null || !mounted) return;
    _cache.clear();
    if (!_filter.isFiltered && _items != null) {
      setState(() {
        _items = [saved, ..._items!];
      });
    }
    _syncInBackground();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Barang "${saved.name}" ditambahkan.')),
      );
  }

  Future<void> _refresh() => _fetch(_filter, showLoading: false);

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
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            child: _offlineNotice == null
                ? const SizedBox(width: double.infinity)
                : _OfflineBanner(message: _offlineNotice!, onRetry: _reload),
          ),
          Expanded(child: _buildResults()),
        ],
      ),
    );
  }

  Widget _buildResults() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      final error = _error;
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
    final items = _items ?? const <Item>[];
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
    final allowQuickDelete = _scope == ItemsScope.mine;
    return ItemsListView(
      items: items,
      onTap: _openDetail,
      onRefresh: _refresh,
      confirmDismiss: allowQuickDelete ? _confirmQuickDelete : null,
      onDismissed: allowQuickDelete ? _optimisticDelete : null,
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

/// Banner saat daftar ditampilkan dari cache memori karena request gagal.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.secondaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 20, color: scheme.onSecondaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Menampilkan data tersimpan. $message',
              style: TextStyle(color: scheme.onSecondaryContainer),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}
