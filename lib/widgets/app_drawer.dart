import 'package:flutter/material.dart';

import 'sharespace_logo.dart';

/// Modul aplikasi pada navigasi. Urutan mengikuti pembagian modul kelompok.
enum AppModule {
  auth('Autentikasi & Akun', Icons.person_outline),
  items('Katalog Barang', Icons.storefront_outlined),
  loans('Transaksi Peminjaman', Icons.swap_horiz),
  cod('Lokasi COD & Jadwal', Icons.place_outlined),
  reviews('Review & Laporan', Icons.star_outline);

  const AppModule(this.title, this.icon);

  final String title;
  final IconData icon;
}

/// Drawer navigasi antarmodul.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key, required this.selected, required this.onSelect});

  final AppModule selected;
  final ValueChanged<AppModule> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              color: scheme.surface,
              border: Border(bottom: BorderSide(color: scheme.outline)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const ShareSpaceLogo(size: 40),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        'ShareSpace',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Pinjam barang, kurangi limbah.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          for (final module in AppModule.values)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: ListTile(
                leading: Icon(module.icon),
                title: Text(
                  module.title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                selected: module == selected,
                selectedColor: scheme.onSecondary,
                selectedTileColor: scheme.secondary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                onTap: () {
                  Navigator.pop(context); // tutup drawer
                  onSelect(module);
                },
              ),
            ),
        ],
      ),
    );
  }
}
