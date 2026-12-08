import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/item_form_page.dart';
import 'package:sharespace_mobile/features/items/presentation/items_page.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Server palsu berstatus: daftar, detail, POST, dan PATCH mengubah data yang sama.
class _FakeServer {
  _FakeServer({bool borrowed = false}) {
    items = [sampleItemJson(id: 1, isAvailable: !borrowed)];
  }

  late List<Map<String, dynamic>> items;
  int listCalls = 0;
  int writeCalls = 0;

  ItemService get service => ItemService(
        baseUrl: 'http://test.local',
        client: MockClient(_handle),
      );

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    if (request.method == 'GET' && path == '/api/v1/items/') {
      listCalls++;
      return _json(items, 200);
    }
    if (request.method == 'GET') {
      final id = int.parse(path.split('/')[4]);
      return _json(items.firstWhere((e) => e['id'] == id), 200);
    }
    writeCalls++;
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    if (request.method == 'POST') {
      final created = {...sampleItemJson(id: 2), ...body};
      items.insert(0, created);
      return _json(created, 201);
    }
    final id = int.parse(path.split('/')[4]);
    final index = items.indexWhere((e) => e['id'] == id);
    items[index] = {...items[index], ...body};
    return _json(items[index], 200);
  }
}

void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpList(
  WidgetTester tester,
  _FakeServer server, {
  bool tall = true,
}) async {
  if (tall) _tallScreen(tester);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: ItemsPage(service: server.service)),
  ));
  await tester.pumpAndSettle();
}

Future<void> _pick(WidgetTester tester, String label, String option) async {
  await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('FAB membuka form; setelah simpan daftar dimuat ulang',
      (tester) async {
    final server = _FakeServer();
    await _pumpList(tester, server);
    expect(server.listCalls, 1);

    await tester.tap(find.byTooltip('Tambah barang'));
    await tester.pumpAndSettle();
    expect(find.byType(ItemFormPage), findsOneWidget);

    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama barang'), 'Kamera Mirrorless');
    await tester.enterText(find.widgetWithText(TextFormField, 'Deskripsi'),
        'Kamera mirrorless lengkap dengan lensa kit dan tas.');
    await _pick(tester, 'Kategori', 'Elektronik');
    await _pick(tester, 'Kondisi', 'Seperti Baru');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(server.writeCalls, 1);
    expect(server.listCalls, 2, reason: 'daftar dimuat ulang setelah simpan');
    expect(find.byType(ItemFormPage), findsNothing);
    expect(find.text('Kamera Mirrorless'), findsOneWidget);
    expect(find.text('Barang "Kamera Mirrorless" ditambahkan.'),
        findsOneWidget);
  });

  testWidgets('menutup form tanpa menyimpan tidak memuat ulang daftar',
      (tester) async {
    final server = _FakeServer();
    await _pumpList(tester, server);

    await tester.tap(find.byTooltip('Tambah barang'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(server.writeCalls, 0);
    expect(server.listCalls, 1);
  });

  testWidgets('daftar yang panjang tidak tertutup tombol tambah',
      (tester) async {
    final server = _FakeServer();
    server.items = [
      for (var i = 1; i <= 12; i++) sampleItemJson(id: i, name: 'Barang $i'),
    ];
    await _pumpList(tester, server, tall: false);

    // Hanya daftar hasil yang di-scroll, bukan baris chip kategori.
    await tester.scrollUntilVisible(
      find.text('Barang 12'),
      300,
      scrollable: find.descendant(
        of: find.byType(RefreshIndicator),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();

    final card = tester.getRect(find.text('Barang 12'));
    final fab = tester.getRect(find.byType(FloatingActionButton));
    expect(card.overlaps(fab), isFalse);
  });

  group('edit dari halaman detail', () {
    testWidgets('simpan memperbarui detail dan daftar', (tester) async {
      final server = _FakeServer();
      await _pumpList(tester, server);

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit barang'));
      await tester.pumpAndSettle();
      expect(find.text('Edit Barang'), findsOneWidget);

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nama barang'), 'Tenda Dome XL');
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(server.writeCalls, 1);
      // Detail langsung menampilkan data baru dan pesan sukses.
      expect(find.text('Detail Barang'), findsOneWidget);
      expect(find.text('Tenda Dome XL'), findsOneWidget);
      expect(find.text('Perubahan disimpan.'), findsOneWidget);
      // Daftar di belakangnya sudah dimuat ulang.
      expect(server.listCalls, 2);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Tenda Dome XL'), findsOneWidget);
    });

    testWidgets('ikon edit tersembunyi saat barang dipinjam', (tester) async {
      final server = _FakeServer(borrowed: true);
      await _pumpList(tester, server);

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsNothing);
      expect(find.textContaining('belum bisa diedit atau dihapus'),
          findsOneWidget);
    });

    testWidgets('ikon edit tersembunyi bila barang sudah dihapus (404)',
        (tester) async {
      final server = _FakeServer();
      final service = ItemService(
        baseUrl: 'http://test.local',
        client: MockClient((request) async {
          if (request.url.path == '/api/v1/items/1/') {
            return _json({'detail': 'No Item matches the given query.'}, 404);
          }
          return _json(server.items, 200);
        }),
      );
      _tallScreen(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: ItemsPage(service: service)),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();

      expect(find.text('Barang tidak ditemukan atau sudah dihapus.'),
          findsOneWidget);
      expect(find.byTooltip('Edit barang'), findsNothing);
    });

    testWidgets(
        'edit langsung memperbarui daftar tanpa spinner walau sync tertunda',
        (tester) async {
      final slowRefresh = Completer<http.Response>();
      var listCalls = 0;
      var item = sampleItemJson(id: 1, name: 'Tenda Dome');
      final service = ItemService(
        baseUrl: 'http://test.local',
        client: MockClient((request) async {
          if (request.method == 'GET' && request.url.path == '/api/v1/items/') {
            listCalls++;
            if (listCalls == 1) return _json([item], 200);
            return slowRefresh.future;
          }
          if (request.method == 'PATCH') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            item = {...item, ...body};
            return _json(item, 200);
          }
          return _json(item, 200);
        }),
      );

      _tallScreen(tester);
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: ItemsPage(service: service)),
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit barang'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama barang'),
        'Tenda Dome Pro',
      );
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Walau refresh latar belakang belum selesai, daftar langsung terbarui
      // tanpa CircularProgressIndicator.
      expect(find.text('Tenda Dome Pro'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      slowRefresh.complete(_json([item], 200));
      await tester.pumpAndSettle();
    });
  });
}
