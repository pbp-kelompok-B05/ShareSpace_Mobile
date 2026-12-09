/// Satu pilihan filter: `value` dikirim ke API, `label` ditampilkan di UI.
class FilterOption {
  const FilterOption(this.value, this.label);

  final String value;
  final String label;
}

// Nilai mengikuti `Item.Category`, `Item.Condition`, dan
// `CatalogFilterForm.SORT_CHOICES` di backend Django.

const List<FilterOption> categoryOptions = [
  FilterOption('electronics', 'Elektronik'),
  FilterOption('household', 'Perkakas & Rumah Tangga'),
  FilterOption('sports', 'Olahraga'),
  FilterOption('books', 'Buku & Alat Tulis'),
  FilterOption('hobby', 'Hobi & Musik'),
  FilterOption('outdoor', 'Outdoor & Camping'),
  FilterOption('other', 'Lainnya'),
];

const List<FilterOption> conditionOptions = [
  FilterOption('like_new', 'Seperti Baru'),
  FilterOption('good', 'Baik'),
  FilterOption('fair', 'Layak Pakai'),
];

const List<FilterOption> sortOptions = [
  FilterOption('newest', 'Terbaru'),
  FilterOption('oldest', 'Terlama'),
  FilterOption('name', 'Nama A–Z'),
  FilterOption('name_desc', 'Nama Z–A'),
];

/// Urutan bawaan; sama dengan default backend.
const String defaultSort = 'newest';
