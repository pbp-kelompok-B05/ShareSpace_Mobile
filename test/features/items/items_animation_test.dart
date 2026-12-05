import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/presentation/item_card.dart';
import 'package:sharespace_mobile/features/items/presentation/items_list_view.dart';

import 'item_test.dart' show sampleItemJson;

List<Item> _items(int count) => [
      for (var i = 1; i <= count; i++)
        Item.fromJson(sampleItemJson(id: i, name: 'Barang $i')),
    ];

Finder _card(String name) => find.widgetWithText(ItemCard, name);

/// Opacity kartu yang dianimasikan (pembungkus terdekat dari [name]).
double _opacityOf(WidgetTester tester, String name) {
  final wrapper = find.ancestor(of: _card(name), matching: find.byType(Opacity));
  return tester.widget<Opacity>(wrapper.first).opacity;
}

Widget _app(List<Item> items) => MaterialApp(
      home: Scaffold(
        body: ItemsListView(items: items, onTap: (_) {}),
      ),
    );

void _screen(WidgetTester tester, {double width = 360, double height = 2500}) {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('daftar', () {
    testWidgets('kartu muncul bergantian dari atas ke bawah', (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(_items(3)));
      // Frame pertama: animasi belum berjalan, semua kartu transparan.
      expect(_opacityOf(tester, 'Barang 1'), 0);

      await tester.pump(const Duration(milliseconds: 100));

      final first = _opacityOf(tester, 'Barang 1');
      final second = _opacityOf(tester, 'Barang 2');
      final third = _opacityOf(tester, 'Barang 3');
      expect(first, greaterThan(second));
      expect(second, greaterThan(third));
      expect(third, 0, reason: 'kartu ketiga belum mulai');

      await tester.pumpAndSettle();
      for (final name in ['Barang 1', 'Barang 2', 'Barang 3']) {
        expect(_opacityOf(tester, name), 1);
      }
    });

    testWidgets('kartu bergeser naik ke posisi akhirnya', (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(_items(1)));
      await tester.pumpAndSettle();
      final settled = tester.getTopLeft(_card('Barang 1')).dy;

      await tester.pumpWidget(_app(_items(1)));
      await tester.pump();
      expect(tester.getTopLeft(_card('Barang 1')).dy, greaterThan(settled));

      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_card('Barang 1')).dy, settled);
    });

    testWidgets('hanya delapan kartu pertama yang dianimasikan',
        (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(_items(10)));
      await tester.pump();

      expect(_opacityOf(tester, 'Barang 8'), 0);
      expect(
        find.ancestor(of: _card('Barang 9'), matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(find.text('Barang 10'), findsOneWidget);
    });

    testWidgets('daftar baru memutar animasi lagi, daftar yang sama tidak',
        (tester) async {
      _screen(tester);
      final items = _items(2);
      await tester.pumpWidget(_app(items));
      await tester.pumpAndSettle();

      // Instance daftar yang sama (rebuild biasa): tidak diulang.
      await tester.pumpWidget(_app(items));
      await tester.pump();
      expect(_opacityOf(tester, 'Barang 1'), 1);

      // Instance baru (mis. hasil muat ulang): animasi dimulai dari awal.
      await tester.pumpWidget(_app(_items(2)));
      await tester.pump();
      expect(_opacityOf(tester, 'Barang 1'), 0);
      await tester.pumpAndSettle();
      expect(_opacityOf(tester, 'Barang 1'), 1);
    });

    testWidgets('daftar kosong tidak error', (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(const []));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });

    testWidgets('pengaturan kurangi animasi: kartu langsung tampil',
        (tester) async {
      _screen(tester);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpWidget(_app(_items(3)));

      expect(
        find.ancestor(of: _card('Barang 1'), matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(find.text('Barang 3'), findsOneWidget);
    });

    testWidgets('animasi selesai tanpa timer tertunda saat halaman dibuang',
        (tester) async {
      _screen(tester);
      await tester.pumpWidget(_app(_items(5)));
      await tester.pump(const Duration(milliseconds: 50));

      // Buang pohon widget di tengah animasi.
      await tester.pumpWidget(const SizedBox.shrink());

      expect(tester.takeException(), isNull);
    });
  });

  group('kartu', () {
    AnimatedScale scaleOf(WidgetTester tester) => tester.widget<AnimatedScale>(
          find.descendant(
            of: find.byType(ItemCard),
            matching: find.byType(AnimatedScale),
          ),
        );

    testWidgets('mengecil saat ditekan dan kembali saat dilepas',
        (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ItemCard(item: _items(1).first, onTap: () {}),
        ),
      ));
      expect(scaleOf(tester).scale, 1);

      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(ItemCard)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(scaleOf(tester).scale, lessThan(1));

      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(scaleOf(tester).scale, 1);
    });

    testWidgets('tetap memanggil onTap', (tester) async {
      var taps = 0;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ItemCard(item: _items(1).first, onTap: () => taps++),
        ),
      ));

      await tester.tap(find.byType(ItemCard));

      expect(taps, 1);
    });

    testWidgets('kurangi animasi: perubahan skala tanpa durasi',
        (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ItemCard(item: _items(1).first, onTap: () {}),
        ),
      ));

      expect(scaleOf(tester).duration, Duration.zero);
    });
  });
}
