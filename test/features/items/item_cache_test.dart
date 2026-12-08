import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/data/item_cache.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';

import 'item_test.dart' show sampleItemJson;

void main() {
  test('menyimpan dan mengambil daftar per kombinasi scope dan filter', () {
    final cache = ItemCache();
    final a = [Item.fromJson(sampleItemJson(id: 1, name: 'Tenda'))];
    final b = [Item.fromJson(sampleItemJson(id: 2, name: 'Raket'))];

    const allFilter = ItemFilter();
    const sportsFilter = ItemFilter(category: 'sports');

    expect(cache.get('all', allFilter), isNull);

    cache.put('all', allFilter, a);
    cache.put('all', sportsFilter, b);

    expect(cache.get('all', allFilter)?.single.name, 'Tenda');
    expect(cache.get('all', sportsFilter)?.single.name, 'Raket');
    expect(cache.get('mine', allFilter), isNull);
  });

  test('daftar hasil cache tidak dapat dimutasi dari luar', () {
    final cache = ItemCache();
    final source = [Item.fromJson(sampleItemJson(id: 1))];
    cache.put('all', const ItemFilter(), source);
    source.clear();

    final cached = cache.get('all', const ItemFilter())!;
    expect(cached, hasLength(1));
    expect(() => cached.clear(), throwsUnsupportedError);
  });

  test('clear menghapus seluruh entri cache', () {
    final cache = ItemCache();
    cache.put('all', const ItemFilter(), [Item.fromJson(sampleItemJson())]);
    cache.put('mine', const ItemFilter(), [Item.fromJson(sampleItemJson())]);

    cache.clear();

    expect(cache.get('all', const ItemFilter()), isNull);
    expect(cache.get('mine', const ItemFilter()), isNull);
  });
}
