import 'package:flutter/material.dart';
import '../../items/data/item.dart';
import '../../items/data/item_service.dart';
import '../../items/presentation/items_list_view.dart';

class LoanItemPickerPage extends StatefulWidget {
  const LoanItemPickerPage({
    super.key,
    required this.username,
  });

  final String username;

  @override
  State<LoanItemPickerPage> createState() {
    return _LoanItemPickerPageState();
  }
}

class _LoanItemPickerPageState extends State<LoanItemPickerPage> {
  final _itemService = ItemService();
  final _searchController = TextEditingController();

  late Future<List<Item>> _items;

  @override
  void initState() {
    super.initState();
    _items = _fetchItems();
  }

  @override
  void dispose() {
    _itemService.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Ambil barang yang tersedia dari katalog.
  Future<List<Item>> _fetchItems() async {
    final filter = ItemFilter(
      query: _searchController.text.trim(),
      availableOnly: true,
    );

    final items = await _itemService.fetchItems(filter);

    final availableItems = <Item>[];

    for (final item in items) {
      // Abaikan barang yang tidak tersedia.
      if (!item.isAvailable) continue;

      // Abaikan barang milik pengguna sendiri.
      if (item.owner.username == widget.username) continue;

      availableItems.add(item);
    }

    return availableItems;
  }

  // Muat ulang katalog.
  void _loadItems() {
    setState(() {
      _items = _fetchItems();
    });
  }

  // Kembalikan barang yang dipilih.
  void _selectItem(Item item) {
    Navigator.pop(context, item);
  }

  // Kolom pencarian barang.
  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Cari barang...',
        border: const OutlineInputBorder(),
        prefixIcon: const Icon(Icons.search),
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () {
            _searchController.clear();
            _loadItems();
          },
        ),
      ),
      onSubmitted: (value) {
        _loadItems();
      },
    );
  }

  // Tampilkan hasil pengambilan barang.
  Widget _buildResult(
    BuildContext context,
    AsyncSnapshot<List<Item>> snapshot,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              snapshot.error.toString(),
              textAlign: TextAlign.center,
            ),
            TextButton(
              onPressed: _loadItems,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final items = snapshot.requireData;

    if (items.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada barang yang tersedia untuk dipinjam.',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ItemsListView(
      items: items,
      onTap: _selectItem,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Barang'),
        actions: [
          IconButton(
            onPressed: _loadItems,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildSearch(),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<List<Item>>(
                future: _items,
                builder: _buildResult,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
