import 'item.dart';

// Batas field mengikuti model `Item` di backend Django.
const int nameMinLength = 3;
const int nameMaxLength = 100;
const int descriptionMinLength = 20;
const int descriptionMaxLength = 1000;
const int imageUrlMaxLength = 500;

/// Isian form tambah/edit barang. Hanya field yang boleh dikirim klien:
/// `is_available`, `is_verified`, dan `owner` diatur server.
class ItemDraft {
  const ItemDraft({
    required this.name,
    required this.description,
    required this.category,
    required this.condition,
    this.imageUrl = '',
  });

  /// Awal form edit: isi dari barang yang ada.
  factory ItemDraft.fromItem(Item item) => ItemDraft(
        name: item.name,
        description: item.description,
        category: item.category,
        condition: item.condition,
        imageUrl: item.imageUrl,
      );

  final String name;
  final String description;

  /// Nilai TextChoices backend (mis. `electronics`), bukan label.
  final String category;
  final String condition;
  final String imageUrl;

  /// Spasi di tepi dibuang, seperti yang dilakukan server sebelum validasi.
  Map<String, String> toJson() => {
        'name': name.trim(),
        'description': description.trim(),
        'category': category,
        'condition': condition,
        'image_url': imageUrl.trim(),
      };
}

// Validator sisi klien. Mengembalikan pesan error, atau null jika valid.
// Server tetap yang memutuskan (mis. ia juga membuang tag HTML).

String? _validateText(
  String? value, {
  required String label,
  required int min,
  required int max,
}) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return '$label wajib diisi.';
  if (text.length < min) return '$label minimal $min karakter.';
  if (text.length > max) return '$label maksimal $max karakter.';
  return null;
}

String? validateName(String? value) => _validateText(
      value,
      label: 'Nama barang',
      min: nameMinLength,
      max: nameMaxLength,
    );

String? validateDescription(String? value) => _validateText(
      value,
      label: 'Deskripsi',
      min: descriptionMinLength,
      max: descriptionMaxLength,
    );

String? validateCategory(String? value) =>
    (value == null || value.isEmpty) ? 'Pilih kategori.' : null;

String? validateCondition(String? value) =>
    (value == null || value.isEmpty) ? 'Pilih kondisi barang.' : null;

/// Opsional: kosong valid. Jika diisi harus http/https dan maksimal 500 karakter.
String? validateImageUrl(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  if (text.length > imageUrlMaxLength) {
    return 'URL foto maksimal $imageUrlMaxLength karakter.';
  }
  final uri = Uri.tryParse(text);
  final validScheme = uri != null &&
      (uri.scheme == 'http' || uri.scheme == 'https') &&
      uri.host.isNotEmpty;
  return validScheme ? null : 'URL foto harus diawali http:// atau https://.';
}
