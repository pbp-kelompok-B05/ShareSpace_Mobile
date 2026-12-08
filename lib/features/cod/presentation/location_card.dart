import 'package:flutter/material.dart';

import '../models/cod_location.dart';

/// Kartu satu lokasi COD tersimpan dengan aksi Lihat (fokus di peta), Edit, dan Hapus.
class LocationCard extends StatelessWidget {
  const LocationCard({
    super.key,
    required this.location,
    this.isSelected = false,
    this.canModify = true,
    this.isDeleting = false,
    this.onView,
    this.onEdit,
    this.onDelete,
  });

  final CodLocation location;
  final bool isSelected;

  /// Bernilai true jika pengguna saat ini adalah pembuat lokasi atau staff.
  final bool canModify;

  /// Menandakan proses hapus sedang berjalan untuk lokasi ini.
  final bool isDeleting;

  /// Memusatkan / menyorot lokasi ini pada peta COD.
  final VoidCallback? onView;

  /// Membuka form ubah lokasi COD.
  final VoidCallback? onEdit;

  /// Memicu penghapusan lokasi COD.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: isSelected ? 3 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? colorScheme.primary : colorScheme.outlineVariant,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on,
                  color: isSelected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location.name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        location.addressLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Koordinat: ${location.latitude.toStringAsFixed(6)}, '
              '${location.longitude.toStringAsFixed(6)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (location.notes.trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(location.notes.trim(), style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: isDeleting ? null : onView,
                  icon: const Icon(Icons.map_outlined, size: 18),
                  label: const Text('Lihat'),
                ),
                if (canModify) ...[
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: isDeleting ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit'),
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: isDeleting ? null : onDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: colorScheme.error,
                    ),
                    icon: isDeleting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.delete_outline, size: 18),
                    label: Text(isDeleting ? 'Menghapus...' : 'Hapus'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
