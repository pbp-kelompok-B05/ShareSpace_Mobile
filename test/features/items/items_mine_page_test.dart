import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/item_form_page.dart';
import 'package:sharespace_mobile/features/items/presentation/items_filter_bar.dart';
import 'package:sharespace_mobile/features/items/presentation/items_page.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

http.Response get _anonymous => _json({
      'detail': 'Authentication credentials were not provided.',
    }, 403);

/// Server palsu: katalog (`/items/`) dan Barang Saya (`/items/mine/`)
/// dibalas oleh closure yang bisa diganti per test.
class _Server {
  Future<http.Response> Function(Uri) catalog = (_) async =>
      _json([sampleItemJson(id: 1, name: 'Tenda Katalog')], 200);
  Future<http.Response> Function(Uri) mine = (_) async =>
      _json([sampleItemJson(id: 2, name: 'Sepeda Saya')], 200);

  /// Hanya request GET (daftar); POST dicatat terpisah.
  final requests = <Uri>[];
  final posts = <Uri>[];

  Iterable<Uri> get catalogRequests =>
      requests.where((u) => u.path == '/api/v1/items/');
  Iterable<Uri> get mineRequests =>
      requests.where((u) => u.path == '/api/v1/items/mine/');

  ItemService get service => ItemService(
        baseUrl: 'http://test.local',
        client: MockClient((request) async {
          if (request.method == 'POST') {
            posts.add(request.url);
            return _json(sampleItemJson(id: 9, name: 'Barang Baru'), 201);
          }
          requests.add(request.url);
          return request.url.path == '/api/v1/items/mine/'
              ? mine(request.url)
              : catalog(request.url);
        }),
      );
}

Future<void> _pump(WidgetTester tester, _Server server) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: ItemsPage(service: server.service)),
  ));
  await tester.pumpAndSettle();
}

Future<void> _openMine(WidgetTester tester) async {
  await tester.tap(find.text('Barang Saya'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('awalnya menampilkan katalog tanpa memanggil Barang Saya',
      (tester) async {
    final server = _Server();
    await _pump(tester, server);

    expect(find.text('Tenda Katalog'), findsOneWidget);
    expect(server.catalogRequests, hasLength(1));
    expect(server.mineRequests, isEmpty);
    final segments = tester.widget<SegmentedButton<ItemsScope>>(
        find.byType(SegmentedButton<ItemsScope>));
    expect(segments.selected, {ItemsScope.all});
  });

  testWidgets('tab Barang Saya memanggil /mine/ dan mengganti isi daftar',
      (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await _openMine(tester);

    expect(server.mineRequests.single.queryParameters, {'sort': 'newest'});
    expect(find.text('Sepeda Saya'), findsOneWidget);
    expect(find.text('Tenda Katalog'), findsNothing);

    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();

    expect(server.catalogRequests, hasLength(2));
    expect(find.text('Tenda Katalog'), findsOneWidget);
    expect(find.text('Sepeda Saya'), findsNothing);
  });

  testWidgets('mengetuk tab yang sedang aktif tidak memuat ulang',
      (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();

    expect(server.requests, hasLength(1));
  });

  testWidgets('filter dipertahankan saat berpindah tab', (tester) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();
    await _openMine(tester);

    expect(server.mineRequests.single.queryParameters['category'], 'sports');

    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();
    expect(server.catalogRequests.last.queryParameters['category'], 'sports');
  });

  testWidgets('pencarian berlaku pada Barang Saya', (tester) async {
    final server = _Server();
    await _pump(tester, server);
    await _openMine(tester);

    await tester.enterText(find.byType(TextField), 'sepeda');
    await tester.pump(ItemsFilterBar.searchDebounce);
    await tester.pumpAndSettle();

    expect(server.mineRequests.last.queryParameters['q'], 'sepeda');
    expect(server.catalogRequests, hasLength(1));
  });

  group('belum login', () {
    testWidgets('menampilkan ajakan login dengan coba lagi', (tester) async {
      final server = _Server()..mine = (_) async => _anonymous;
      await _pump(tester, server);

      await _openMine(tester);

      expect(find.text('Masuk terlebih dahulu untuk melihat barang milikmu.'),
          findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      // Bukan tampilan gangguan jaringan.
      expect(find.byIcon(Icons.cloud_off), findsNothing);

      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(server.mineRequests, hasLength(2));
    });

    testWidgets('setelah login tersedia, coba lagi menampilkan barang',
        (tester) async {
      var loggedIn = false;
      final server = _Server()
        ..mine = (_) async => loggedIn
            ? _json([sampleItemJson(id: 2, name: 'Sepeda Saya')], 200)
            : _anonymous;
      await _pump(tester, server);
      await _openMine(tester);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);

      loggedIn = true;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Sepeda Saya'), findsOneWidget);
    });

    testWidgets('katalog tetap bisa dilihat', (tester) async {
      final server = _Server()..mine = (_) async => _anonymous;
      await _pump(tester, server);
      await _openMine(tester);

      await tester.tap(find.text('Katalog'));
      await tester.pumpAndSettle();

      expect(find.text('Tenda Katalog'), findsOneWidget);
    });
  });

  testWidgets('gangguan jaringan di Barang Saya memakai pesan koneksi',
      (tester) async {
    final server = _Server()
      ..mine = (_) async => throw http.ClientException('putus');
    await _pump(tester, server);

    await _openMine(tester);

    expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsNothing);
  });

  group('kosong', () {
    testWidgets('belum punya barang: ajakan menambah yang membuka form',
        (tester) async {
      final server = _Server()..mine = (_) async => _json([], 200);
      await _pump(tester, server);

      await _openMine(tester);

      expect(find.text('Kamu belum memiliki barang.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Tambah barang'));
      await tester.pumpAndSettle();
      expect(find.byType(ItemFormPage), findsOneWidget);
    });

    testWidgets('hasil kosong karena filter menawarkan reset', (tester) async {
      final server = _Server()
        ..mine = (uri) async => _json(
              uri.queryParameters.containsKey('category')
                  ? []
                  : [sampleItemJson(id: 2, name: 'Sepeda Saya')],
              200,
            );
      await _pump(tester, server);
      await _openMine(tester);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada barang yang cocok dengan filter.'),
          findsOneWidget);
      expect(find.text('Kamu belum memiliki barang.'), findsNothing);

      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(find.text('Sepeda Saya'), findsOneWidget);
    });
  });

  testWidgets('menambah barang dari Barang Saya memuat ulang daftar milik sendiri',
      (tester) async {
    final server = _Server()..mine = (_) async => _json([], 200);
    await _pump(tester, server);
    await _openMine(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Tambah barang'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama barang'), 'Barang Baru');
    await tester.enterText(find.widgetWithText(TextFormField, 'Deskripsi'),
        'Deskripsi barang baru yang cukup panjang.');
    for (final pair in [
      ('Kategori', 'Lainnya'),
      ('Kondisi', 'Baik'),
    ]) {
      await tester
          .tap(find.widgetWithText(DropdownButtonFormField<String>, pair.$1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(pair.$2).last);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();

    expect(server.posts, hasLength(1));
    expect(server.mineRequests, hasLength(2), reason: 'daftar milik dimuat ulang');
    expect(server.catalogRequests, hasLength(1), reason: 'bukan katalog');
  });

  testWidgets('respons Barang Saya yang terlambat tidak menimpa katalog',
      (tester) async {
    final slow = Completer<http.Response>();
    final server = _Server()..mine = (_) => slow.future;
    await _pump(tester, server);

    await tester.tap(find.text('Barang Saya'));
    await tester.pump();
    await tester.tap(find.text('Katalog'));
    await tester.pumpAndSettle();
    expect(find.text('Tenda Katalog'), findsOneWidget);

    slow.complete(_json([sampleItemJson(id: 2, name: 'Sepeda Saya')], 200));
    await tester.pumpAndSettle();

    expect(find.text('Tenda Katalog'), findsOneWidget);
    expect(find.text('Sepeda Saya'), findsNothing);
  });

  testWidgets('tombol Masuk tampil saat onLoginTap diberikan di Barang Saya',
      (tester) async {
    var loginTapped = 0;
    final server = _Server()..mine = (_) async => _anonymous;
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemsPage(
          service: server.service,
          onLoginTap: () => loginTapped++,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await _openMine(tester);

    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(loginTapped, 1);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(server.mineRequests, hasLength(2));
  });

  testWidgets('currentUserId diteruskan dari ItemsPage ke ItemDetailPage',
      (tester) async {
    // sampleItemJson memakai owner id = 7 (budi).
    final server = _Server();
    final service = ItemService(
      baseUrl: 'http://test.local',
      client: MockClient((request) async {
        if (request.url.path == '/api/v1/items/1/') {
          return _json(sampleItemJson(id: 1, name: 'Tenda Katalog'), 200);
        }
        return server.catalog(request.url);
      }),
    );

    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ItemsPage(service: service, currentUserId: 99),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tenda Katalog'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.byTooltip('Edit barang'), findsNothing);
    expect(find.byTooltip('Hapus barang'), findsNothing);
  });
}
