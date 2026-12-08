import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/data/item_draft.dart';

import 'item_test.dart' show sampleItemJson;

void main() {
  group('validateName', () {
    test('kosong atau spasi saja wajib diisi', () {
      expect(validateName(null), 'Nama barang wajib diisi.');
      expect(validateName(''), 'Nama barang wajib diisi.');
      expect(validateName('   '), 'Nama barang wajib diisi.');
    });

    test('batas bawah 3 dihitung setelah spasi tepi dibuang', () {
      expect(validateName('ab'), contains('minimal 3'));
      expect(validateName('  ab  '), contains('minimal 3'));
      expect(validateName('abc'), isNull);
      expect(validateName('  abc  '), isNull);
    });

    test('batas atas 100', () {
      expect(validateName('a' * 100), isNull);
      expect(validateName('a' * 101), contains('maksimal 100'));
    });
  });

  group('validateDescription', () {
    test('batas bawah 20 dan atas 1000', () {
      expect(validateDescription(''), 'Deskripsi wajib diisi.');
      expect(validateDescription('a' * 19), contains('minimal 20'));
      expect(validateDescription('a' * 20), isNull);
      expect(validateDescription('a' * 1000), isNull);
      expect(validateDescription('a' * 1001), contains('maksimal 1000'));
    });

    test('spasi di tepi tidak dihitung', () {
      expect(validateDescription('${' ' * 10}${'a' * 15}${' ' * 10}'),
          contains('minimal 20'));
    });
  });

  group('validateCategory dan validateCondition', () {
    test('wajib dipilih', () {
      expect(validateCategory(null), 'Pilih kategori.');
      expect(validateCategory(''), 'Pilih kategori.');
      expect(validateCategory('sports'), isNull);
      expect(validateCondition(null), 'Pilih kondisi barang.');
      expect(validateCondition('good'), isNull);
    });
  });

  group('validateImageUrl', () {
    test('kosong valid karena opsional', () {
      expect(validateImageUrl(null), isNull);
      expect(validateImageUrl(''), isNull);
      expect(validateImageUrl('   '), isNull);
    });

    test('http dan https valid', () {
      expect(validateImageUrl('http://example.com/a.jpg'), isNull);
      expect(validateImageUrl('https://example.com/a.jpg'), isNull);
    });

    test('skema lain atau tanpa host ditolak', () {
      const message = 'URL foto harus diawali http:// atau https://.';
      expect(validateImageUrl('ftp://example.com/a.jpg'), message);
      expect(validateImageUrl('example.com/a.jpg'), message);
      expect(validateImageUrl('javascript:alert(1)'), message);
      expect(validateImageUrl('https://'), message);
    });

    test('maksimal 500 karakter', () {
      final ok = 'https://e.com/${'a' * (500 - 14)}';
      expect(ok.length, 500);
      expect(validateImageUrl(ok), isNull);
      expect(validateImageUrl('${ok}a'), contains('maksimal 500'));
    });
  });

  group('ItemDraft', () {
    test('toJson hanya memuat field yang boleh dikirim dan memangkas spasi', () {
      const draft = ItemDraft(
        name: '  Tenda Dome ',
        description: ' Tenda kapasitas empat orang. ',
        category: 'outdoor',
        condition: 'good',
        imageUrl: ' https://e.com/a.jpg ',
      );

      expect(draft.toJson(), {
        'name': 'Tenda Dome',
        'description': 'Tenda kapasitas empat orang.',
        'category': 'outdoor',
        'condition': 'good',
        'image_url': 'https://e.com/a.jpg',
      });
    });

    test('fromItem mengambil isian dari barang', () {
      final draft = ItemDraft.fromItem(
        Item.fromJson(sampleItemJson(imageUrl: 'https://e.com/a.jpg')),
      );

      expect(draft.name, 'Tenda Dome');
      expect(draft.category, 'outdoor');
      expect(draft.condition, 'good');
      expect(draft.imageUrl, 'https://e.com/a.jpg');
    });
  });
}
