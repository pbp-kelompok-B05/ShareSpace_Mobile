import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/presentation/item_card.dart';
import 'package:sharespace_mobile/features/items/presentation/items_list_view.dart';

import 'item_test.dart' show sampleItemJson;

Item _item(int id, {String? name}) =>
    Item.fromJson(sampleItemJson(id: id, name: name ?? 'Barang $id'));

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required List<Item> items,
  ValueChanged<Item>? onTap,
  double height = 900,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: ItemsListView(items: items, onTap: onTap ?? (_) {}),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _card(String name) => find.widgetWithText(ItemCard, name);

void main() {
  test('itemColumnsFor mengikuti breakpoint 600 dan 900 dp', () {
    expect(itemColumnsFor(320), 1);
    expect(itemColumnsFor(599.9), 1);
    expect(itemColumnsFor(600), 2);
    expect(itemColumnsFor(899.9), 2);
    expect(itemColumnsFor(900), 3);
    expect(itemColumnsFor(1600), 3);
  });

  testWidgets('ponsel: satu kolom, kartu bertumpuk', (tester) async {
    await _pump(
      tester,
      width: 360,
      items: [for (var i = 1; i <= 3; i++) _item(i)],
    );

    final first = tester.getTopLeft(_card('Barang 1'));
    final second = tester.getTopLeft(_card('Barang 2'));
    expect(second.dx, first.dx);
    expect(second.dy, greaterThan(first.dy));
  });

  testWidgets('tablet 700 dp: dua kolom berdampingan', (tester) async {
    await _pump(
      tester,
      width: 700,
      items: [for (var i = 1; i <= 4; i++) _item(i)],
    );

    final first = tester.getTopLeft(_card('Barang 1'));
    final second = tester.getTopLeft(_card('Barang 2'));
    final third = tester.getTopLeft(_card('Barang 3'));
    expect(second.dy, first.dy);
    expect(second.dx, greaterThan(first.dx));
    expect(third.dx, first.dx);
    expect(third.dy, greaterThan(first.dy));
  });

  testWidgets('tablet 1000 dp: tiga kolom', (tester) async {
    await _pump(
      tester,
      width: 1000,
      items: [for (var i = 1; i <= 4; i++) _item(i)],
    );

    final tops = [
      for (var i = 1; i <= 3; i++) tester.getTopLeft(_card('Barang $i')).dy,
    ];
    expect(tops.toSet(), hasLength(1));
    final fourth = tester.getTopLeft(_card('Barang 4'));
    expect(fourth.dx, tester.getTopLeft(_card('Barang 1')).dx);
    expect(fourth.dy, greaterThan(tops.first));
  });

  testWidgets('kartu satu baris sama tinggi walau judulnya berbeda panjang',
      (tester) async {
    await _pump(
      tester,
      width: 700,
      items: [
        _item(1, name: 'Tenda'),
        _item(2, name: 'Tenda dome kapasitas besar untuk empat orang camping'),
      ],
    );

    expect(
      tester.getSize(_card('Tenda')).height,
      tester.getSize(find.byType(ItemCard).last).height,
    );
  });

  testWidgets('baris terakhir yang tidak penuh menjaga lebar kartu',
      (tester) async {
    await _pump(
      tester,
      width: 700,
      items: [for (var i = 1; i <= 3; i++) _item(i)],
    );

    expect(
      tester.getSize(_card('Barang 3')).width,
      tester.getSize(_card('Barang 1')).width,
    );
  });

  testWidgets('layar sangat lebar: isi dibatasi 1200 dp dan di tengah',
      (tester) async {
    await _pump(
      tester,
      width: 1600,
      items: [for (var i = 1; i <= 3; i++) _item(i)],
    );

    final left = tester.getTopLeft(_card('Barang 1')).dx;
    final right = tester.getTopRight(_card('Barang 3')).dx;
    expect(left, greaterThanOrEqualTo((1600 - 1200) / 2));
    // Simetris: ruang kiri dan kanan sama.
    expect(left, closeTo(1600 - right, 1));
  });

  testWidgets('tidak overflow dengan font besar di dua kolom', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await _pump(
      tester,
      width: 700,
      items: [
        _item(1, name: 'Tenda dome kapasitas besar untuk empat orang camping'),
        _item(2, name: 'Bor listrik'),
      ],
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('mengetuk kartu di grid memanggil onTap dengan barangnya',
      (tester) async {
    Item? tapped;
    await _pump(
      tester,
      width: 700,
      items: [for (var i = 1; i <= 4; i++) _item(i)],
      onTap: (item) => tapped = item,
    );

    await tester.tap(_card('Barang 4'));

    expect(tapped?.id, 4);
  });

  testWidgets('daftar panjang bisa di-scroll sampai item terakhir',
      (tester) async {
    await _pump(
      tester,
      width: 700,
      height: 500,
      items: [for (var i = 1; i <= 20; i++) _item(i)],
    );

    await tester.scrollUntilVisible(find.text('Barang 20'), 300);
    expect(find.text('Barang 20'), findsOneWidget);
  });

  testWidgets('tarik untuk menyegarkan hanya ada bila onRefresh diberikan',
      (tester) async {
    await _pump(tester, width: 360, items: [_item(1)]);
    expect(find.byType(RefreshIndicator), findsNothing);

    tester.view.physicalSize = const Size(360, 900);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemsListView(
          items: [_item(1)],
          onTap: (_) {},
          onRefresh: () async {},
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(RefreshIndicator), findsOneWidget);
  });
}
