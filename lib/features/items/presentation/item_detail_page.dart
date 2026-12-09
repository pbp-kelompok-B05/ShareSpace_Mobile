import 'package:flutter/material.dart';

import '../data/item.dart';
import '../data/item_service.dart';
import 'item_form_page.dart';
import 'item_widgets.dart';

const _monthNames = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// Tanggal bahasa Indonesia, mis. `1 November 2026`.
String formatDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

/// Lebar minimum (dp) untuk tata letak dua kolom (foto di samping teks).
const double _wideLayoutBreakpoint = 600;

/// Halaman detail satu barang.
///
/// Data dari daftar langsung ditampilkan, lalu dimuat ulang dari
/// `GET /api/v1/items/{id}/` supaya status terbaru (mis. sudah dipinjam)
/// akurat. Selama memuat tampil indikator tipis; jika gagal tampil pesan
/// dengan tombol coba lagi; jika 404 (barang sudah dihapus) tampil halaman
/// "tidak ditemukan".
class ItemDetailPage extends StatefulWidget {
  const ItemDetailPage({
    super.key,
    required this.item,
    required this.service,
    this.onChanged,
    this.onUpdated,
    this.onDeleted,
    this.currentUserId,
    this.currentUsername,
    this.isAuthenticated = true,
    this.isStaff = false,
  });

  /// Data awal dari daftar katalog.
  final Item item;
  final ItemService service;

  /// Dipanggil setelah barang berubah (mis. 404 saat hapus), agar daftar disegarkan.
  final VoidCallback? onChanged;

  /// Dipanggil dengan [Item] terbaru setelah edit berhasil, untuk pembaruan instan.
  final ValueChanged<Item>? onUpdated;

  /// Dipanggil setelah barang berhasil dihapus, sebelum halaman ini menutup.
  final ValueChanged<Item>? onDeleted;

  /// ID pengguna yang sedang login; dipakai untuk menyembunyikan tombol
  /// edit/hapus pada barang milik orang lain. Null bila sesi belum tersambung.
  final int? currentUserId;

  /// Username pengguna yang sedang login; dipakai sebagai cadangan pengecekan
  /// pemilik saat [currentUserId] belum tersedia.
  final String? currentUsername;

  /// False bila pengguna dipastikan belum login (tamu); tombol edit/hapus
  /// disembunyikan. Default true agar halaman tetap kompatibel saat status
  /// sesi belum disuntikkan dan server yang memutuskan (401/403).
  final bool isAuthenticated;

  /// True bila pengguna yang login adalah admin/staff.
  final bool isStaff;

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  late Item _item = widget.item;
  bool _refreshing = false;
  bool _deleting = false;
  ApiException? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// Ambil data terbaru. `async`/`await` menjeda fungsi sampai Future selesai
  /// tanpa memblokir UI; `mounted` dicek karena halaman bisa ditutup saat menunggu.
  Future<void> _refresh() async {
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final fresh = await widget.service.fetchItem(widget.item.id);
      if (!mounted) return;
      setState(() {
        _item = fresh;
        _refreshing = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _refreshing = false;
      });
    }
  }

  bool get _notFound => _error?.statusCode == 404;

  /// Hanya pemilik atau staff yang sudah login yang melihat tombol edit/hapus.
  /// Jika status sesi belum disuntikkan, tombol tetap tampil dan server yang
  /// memutuskan (401/403).
  bool get _canManage {
    if (!widget.isAuthenticated) return false;
    if (widget.isStaff) return true;
    final userId = widget.currentUserId;
    if (userId != null) return _item.owner.id == userId;
    final username = widget.currentUsername?.trim();
    if (username != null && username.isNotEmpty) {
      return _item.owner.username.toLowerCase() == username.toLowerCase();
    }
    return true;
  }

  Future<bool> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus barang?'),
        content: Text('Barang "${_item.name}" akan dihapus dari katalog.'),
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

  /// Konfirmasi, lalu hapus di server. Daftar baru berubah setelah server
  /// menjawab sukses (204); gagal tetap di halaman ini dengan alasannya.
  Future<void> _delete() async {
    if (_deleting) return;
    if (!await _confirmDelete() || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _deleting = true);
    try {
      await widget.service.deleteItem(_item.id);
      if (!mounted) return;
      widget.onDeleted?.call(_item);
      navigator.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      if (e.statusCode == 404) {
        // Sudah terhapus di tempat lain (mis. situs web): segarkan daftar.
        widget.onChanged?.call();
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(content: Text('Barang ini sudah tidak ada.')),
          );
        navigator.pop();
        return;
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<Item>(
      MaterialPageRoute(
        builder: (_) => ItemFormPage(service: widget.service, item: _item),
      ),
    );
    if (saved == null || !mounted) return;
    setState(() => _item = saved);
    widget.onUpdated?.call(saved);
    widget.onChanged?.call();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Perubahan disimpan.')));
  }

  @override
  Widget build(BuildContext context) {
    // Tahan tombol kembali selama penghapusan berjalan.
    return PopScope(
      canPop: !_deleting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Barang'),
          actions: [
            // Barang yang sedang dipinjam atau bukan milik user tidak bisa
            // diedit/dihapus; server tetap yang memutuskan (403).
            if (!_notFound && _item.isAvailable && _canManage) ...[
              IconButton(
                tooltip: 'Edit barang',
                icon: const Icon(Icons.edit_outlined),
                onPressed: _deleting ? null : _edit,
              ),
              IconButton(
                tooltip: 'Hapus barang',
                icon: const Icon(Icons.delete_outline),
                onPressed: _deleting ? null : _delete,
              ),
            ],
          ],
        ),
        body: _notFound ? const _NotFoundView() : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Ruang tetap agar tata letak tidak bergeser saat indikator muncul.
        SizedBox(
          height: 4,
          child: (_refreshing || _deleting)
              ? const LinearProgressIndicator()
              : null,
        ),
        // AnimatedSize: banner melebar dan menyempit halus, tanpa loncatan.
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: _error == null
              ? const SizedBox(width: double.infinity)
              : _ErrorBanner(message: _error!.message, onRetry: _refresh),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _wideLayoutBreakpoint;
              final image = Hero(
                tag: itemImageHeroTag(_item.id),
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ItemImage(item: _item, iconSize: 72, borderRadius: 12),
                ),
              );
              final info = _ItemInfo(item: _item);
              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(flex: 5, child: image),
                              const SizedBox(width: 24),
                              Expanded(flex: 6, child: info),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [image, const SizedBox(height: 16), info],
                          ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ItemInfo extends StatelessWidget {
  const _ItemInfo({required this.item});

  final Item item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final created = item.createdAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.name,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            AvailabilityBadge(isAvailable: item.isAvailable),
            if (item.isVerified)
              const Chip(
                avatar: Icon(Icons.verified, size: 18),
                label: Text('Terverifikasi'),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${item.categoryDisplay} · ${item.conditionDisplay}',
          style: theme.textTheme.bodyMedium?.copyWith(color: muted),
        ),
        const SizedBox(height: 16),
        Text(item.description, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 16),
        const Divider(),
        const SizedBox(height: 8),
        Row(
          children: [
            Icon(Icons.person_outline, size: 20, color: muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Pemilik: ${item.owner.username}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
        if (created != null) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined, size: 20, color: muted),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Ditambahkan ${formatDate(created.toLocal())}',
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ],
        if (!item.isAvailable) ...[
          const SizedBox(height: 16),
          const _BorrowedNotice(),
        ],
      ],
    );
  }
}

/// Alasan aksi ubah/hapus tidak tersedia saat barang sedang dipinjam.
class _BorrowedNotice extends StatelessWidget {
  const _BorrowedNotice();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Barang ini sedang dipinjam, jadi belum bisa diedit atau dihapus.',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Icon(Icons.cloud_off, color: scheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Gagal memuat data terbaru. $message',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _NotFoundView extends StatelessWidget {
  const _NotFoundView();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Scroll agar aman dari overflow di layar pendek atau font besar.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search_off, size: 56, color: scheme.onSurfaceVariant),
            const SizedBox(height: 12),
            const Text(
              'Barang tidak ditemukan atau sudah dihapus.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Kembali ke katalog'),
            ),
          ],
        ),
      ),
    );
  }
}
