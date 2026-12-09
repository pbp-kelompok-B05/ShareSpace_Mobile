import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/features/items/data/item_options.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';

void main() {
  group('ItemFilter', () {
    test('default hanya mengirim sort', () {
      expect(const ItemFilter().toQuery(), {'sort': 'newest'});
    });

    test('toQuery memuat semua filter aktif dan memangkas spasi q', () {
      const filter = ItemFilter(
        query: '  tenda ',
        category: 'outdoor',
        condition: 'good',
        availableOnly: true,
        sort: 'name',
      );
      expect(filter.toQuery(), {
        'q': 'tenda',
        'category': 'outdoor',
        'condition': 'good',
        'available': 'true',
        'sort': 'name',
      });
    });

    test('copyWith hanya mengubah field yang diberikan', () {
      const base = ItemFilter(category: 'books', sort: 'oldest');
      final next = base.copyWith(query: 'novel');
      expect(next.query, 'novel');
      expect(next.category, 'books');
      expect(next.sort, 'oldest');
    });

    test('copyWith bisa mengosongkan kategori', () {
      const base = ItemFilter(category: 'books');
      expect(base.copyWith(category: '').category, isEmpty);
    });

    test('isFiltered tidak menghitung sort dan q berisi spasi saja', () {
      expect(const ItemFilter().isFiltered, isFalse);
      expect(const ItemFilter(sort: 'name').isFiltered, isFalse);
      expect(const ItemFilter(query: '   ').isFiltered, isFalse);
      expect(const ItemFilter(category: 'sports').isFiltered, isTrue);
      expect(const ItemFilter(availableOnly: true).isFiltered, isTrue);
    });

    test('sheetActiveCount menghitung kondisi, tersedia, dan sort non-default',
        () {
      expect(const ItemFilter().sheetActiveCount, 0);
      expect(
        const ItemFilter(
          condition: 'fair',
          availableOnly: true,
          sort: 'name_desc',
        ).sheetActiveCount,
        3,
      );
      // Kategori dan q tampil di luar sheet, jadi tidak ikut dihitung.
      expect(
        const ItemFilter(category: 'books', query: 'x').sheetActiveCount,
        0,
      );
    });
  });

  group('opsi filter', () {
    // Nilai harus sama dengan TextChoices dan SORT_CHOICES di backend.
    test('nilai kategori', () {
      expect(categoryOptions.map((o) => o.value), [
        'electronics',
        'household',
        'sports',
        'books',
        'hobby',
        'outdoor',
        'other',
      ]);
    });

    test('nilai kondisi', () {
      expect(conditionOptions.map((o) => o.value), [
        'like_new',
        'good',
        'fair',
      ]);
    });

    test('nilai sort', () {
      expect(sortOptions.map((o) => o.value), [
        'newest',
        'oldest',
        'name',
        'name_desc',
      ]);
      expect(defaultSort, 'newest');
    });
  });
}
