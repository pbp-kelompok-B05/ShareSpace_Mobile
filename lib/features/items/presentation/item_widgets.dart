import 'package:flutter/material.dart';

import '../data/item.dart';

/// Ikon pengganti per kategori jika foto kosong atau gagal dimuat.
/// (Placeholder dari server berformat SVG sehingga tidak dipakai di Flutter.)
IconData categoryIcon(String category) => switch (category) {
      'electronics' => Icons.devices_other,
      'household' => Icons.handyman,
      'sports' => Icons.sports_soccer,
      'books' => Icons.menu_book,
      'hobby' => Icons.piano,
      'outdoor' => Icons.terrain,
      _ => Icons.inventory_2,
    };

/// Tag Hero yang sama di kartu dan halaman detail untuk transisi foto.
Object itemImageHeroTag(int itemId) => 'item-image-$itemId';

/// Foto barang dari `image_url`, dengan placeholder ikon kategori bila kosong,
/// gagal dimuat, atau sedang dimuat. Tanpa [size], mengisi ruang induknya.
class ItemImage extends StatelessWidget {
  const ItemImage({
    super.key,
    required this.item,
    this.size,
    this.iconSize = 36,
    this.borderRadius = 8,
  });

  final Item item;
  final double? size;
  final double iconSize;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      color: scheme.secondary,
      child: Icon(
        categoryIcon(item.category),
        color: scheme.primary,
        size: iconSize,
      ),
    );
    return Semantics(
      label: 'Foto ${item.name}',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: item.imageUrl.isEmpty
            ? placeholder
            : Image.network(
                item.imageUrl,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
              ),
      ),
    );
  }
}

/// Badge status peminjaman: "Tersedia" atau "Sedang Dipinjam".
class AvailabilityBadge extends StatelessWidget {
  const AvailabilityBadge({super.key, required this.isAvailable});

  final bool isAvailable;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // Warna amber/on-amber mengikuti badge "Sedang Dipinjam" di web.
    final background =
        isAvailable ? scheme.secondary : const Color(0xFFF2B632);
    final foreground = isAvailable ? scheme.onSecondary : const Color(0xFF3B2A04);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isAvailable ? 'Tersedia' : 'Sedang Dipinjam',
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
