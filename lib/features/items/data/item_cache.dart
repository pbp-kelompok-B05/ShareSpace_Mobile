import 'item.dart';
import 'item_service.dart';

/// Cache ringan di memori untuk daftar katalog dan Barang Saya.
///
/// Menyimpan hasil terakhir per kombinasi `(scope, filter)` sehingga saat
/// perangkat offline atau server bermasalah, daftar terakhir tetap bisa
/// ditampilkan tanpa menambah dependency penyimpanan lokal.
class ItemCache {
  final Map<String, List<Item>> _entries = {};

  static String _key(String scope, ItemFilter filter) {
    final entries = filter.toQuery().entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    final query = entries.map((e) => '${e.key}=${e.value}').join('&');
    return '$scope|$query';
  }

  /// Ambil salinan daftar yang tersimpan, atau null jika belum ada.
  List<Item>? get(String scope, ItemFilter filter) =>
      _entries[_key(scope, filter)];

  /// Simpan daftar hasil pemanggilan API untuk kombinasi [scope] dan [filter].
  void put(String scope, ItemFilter filter, List<Item> items) {
    _entries[_key(scope, filter)] = List<Item>.unmodifiable(items);
  }

  /// Hapus seluruh isi cache (dipanggil setelah mutasi tambah/edit/hapus).
  void clear() => _entries.clear();
}
