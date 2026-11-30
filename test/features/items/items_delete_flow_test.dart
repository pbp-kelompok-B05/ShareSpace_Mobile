import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/items_page.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Server palsu berstatus. Balasan DELETE bisa diatur lewat [onDelete];
/// bila null, DELETE sukses (204) dan barang hilang dari daftar.
class _FakeServer {
  _FakeServer({bool borrowed = false}) {
    items = [sampleItemJson(id: 1, isAvailable: !borrowed)];
  }

  late List<Map<String, dynamic>> items;
  Future<http.Response> Function()? onDelete;
  int listCalls = 0;
  final deleted = <Uri>[];

  ItemService get service => ItemService(
        baseUrl: 'http://test.local',
        client: MockClient(_handle),
      );

  Future<http.Response> _handle(http.Request request) async {
    final path = request.url.path;
    if (request.method == 'DELETE') {
      deleted.add(request.url);
      if (onDelete != null) return onDelete!();
      items.removeWhere((e) => e['id'] == 1);
      return http.Response('', 204);
    }
    if (path == '/api/v1/items/') {
      listCalls++;
      return _json(items, 200);
    }
    return _json(items.first, 200);
  }
}

Future<void> _openDetail(WidgetTester tester, _FakeServer server) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: ItemsPage(service: server.service)),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Tenda Dome'));
  await tester.pumpAndSettle();
}

Future<void> _tapDeleteAndConfirm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Hapus barang'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Hapus'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('dialog konfirmasi menyebut nama barang; Batal tidak menghapus',
      (tester) async {
    final server = _FakeServer();
    await _openDetail(tester, server);

    await tester.tap(find.byTooltip('Hapus barang'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus barang?'), findsOneWidget);
    expect(find.text('Barang "Tenda Dome" akan dihapus dari katalog.'),
        findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Hapus barang?'), findsNothing);
    expect(find.text('Detail Barang'), findsOneWidget);
    expect(server.deleted, isEmpty);
  });

  testWidgets('hapus berhasil: kirim DELETE, detail menutup, daftar diperbarui',
      (tester) async {
    final server = _FakeServer();
    await _openDetail(tester, server);
    expect(server.listCalls, 1);

    await _tapDeleteAndConfirm(tester);

    expect(server.deleted.single.path, '/api/v1/items/1/');
    expect(find.text('Detail Barang'), findsNothing);
    expect(server.listCalls, 2, reason: 'daftar dimuat ulang');
    expect(find.text('Tenda Dome'), findsNothing);
    expect(find.text('Belum ada barang di katalog.'), findsOneWidget);
    expect(find.text('Barang "Tenda Dome" dihapus.'), findsOneWidget);
  });

  testWidgets('403 barang dipinjam: tetap di detail dengan alasan dari server',
      (tester) async {
    final server = _FakeServer()
      ..onDelete = () async => _json({
            'detail':
                'Barang sedang dipinjam sehingga tidak dapat diubah atau dihapus.',
          }, 403);
    await _openDetail(tester, server);

    await _tapDeleteAndConfirm(tester);

    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.textContaining('Barang sedang dipinjam sehingga'),
        findsOneWidget);
    expect(server.listCalls, 1, reason: 'daftar tidak berubah');
    // Aksi aktif lagi.
    final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.delete_outline));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('403 anonim menampilkan pesan login', (tester) async {
    final server = _FakeServer()
      ..onDelete = () async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 403);
    await _openDetail(tester, server);

    await _tapDeleteAndConfirm(tester);

    expect(find.text('Silakan login terlebih dahulu.'), findsOneWidget);
    expect(find.text('Detail Barang'), findsOneWidget);
  });

  testWidgets('gangguan jaringan menampilkan pesan dan tetap di detail',
      (tester) async {
    final server = _FakeServer()
      ..onDelete = () async => throw http.ClientException('putus');
    await _openDetail(tester, server);

    await _tapDeleteAndConfirm(tester);

    expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
    expect(find.text('Detail Barang'), findsOneWidget);
  });

  testWidgets('404: barang sudah terhapus, kembali ke daftar yang disegarkan',
      (tester) async {
    final server = _FakeServer();
    server.onDelete = () async {
      // Dihapus di situs web lebih dulu.
      server.items.clear();
      return _json({'detail': 'No Item matches the given query.'}, 404);
    };
    await _openDetail(tester, server);

    await _tapDeleteAndConfirm(tester);

    expect(find.text('Detail Barang'), findsNothing);
    expect(find.text('Barang ini sudah tidak ada.'), findsOneWidget);
    expect(server.listCalls, 2);
    expect(find.text('Belum ada barang di katalog.'), findsOneWidget);
  });

  testWidgets(
      'selama menghapus: aksi dinonaktifkan, kembali ditahan, tidak kirim dua kali',
      (tester) async {
    final completer = Completer<http.Response>();
    final server = _FakeServer()..onDelete = () => completer.future;
    await _openDetail(tester, server);

    await tester.tap(find.byTooltip('Hapus barang'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    // Indikator memuat beranimasi terus, jadi jangan pakai pumpAndSettle
    // selama request masih tertunda.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    for (final icon in [Icons.edit_outlined, Icons.delete_outline]) {
      final button =
          tester.widget<IconButton>(find.widgetWithIcon(IconButton, icon));
      expect(button.onPressed, isNull);
    }
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(server.deleted, hasLength(1));

    // Tombol kembali ditahan selama request berjalan.
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Detail Barang'), findsOneWidget);

    server.items.clear();
    completer.complete(http.Response('', 204));
    await tester.pumpAndSettle();

    expect(server.deleted, hasLength(1));
    expect(find.text('Detail Barang'), findsNothing);
  });

  testWidgets('ikon hapus tersembunyi saat barang dipinjam', (tester) async {
    final server = _FakeServer(borrowed: true);
    await _openDetail(tester, server);

    expect(find.byTooltip('Hapus barang'), findsNothing);
    expect(find.byTooltip('Edit barang'), findsNothing);
  });
}
