import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/items_filter_bar.dart';
import 'package:sharespace_mobile/features/items/presentation/items_page.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _ok(Object body) => http.Response(
      jsonEncode(body),
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

/// Service palsu yang mencatat query tiap request dan membalas lewat [reply].
class _Harness {
  _Harness(Future<http.Response> Function(Map<String, String> query) reply) {
    service = ItemService(
      baseUrl: 'http://test.local',
      client: MockClient((request) {
        requests.add(request.url.queryParameters);
        return reply(request.url.queryParameters);
      }),
    );
  }

  final requests = <Map<String, String>>[];
  late final ItemService service;

  Widget get app => MaterialApp(
        home: Scaffold(body: ItemsPage(service: service)),
      );
}

const _debounce = ItemsFilterBar.searchDebounce;

void main() {
  testWidgets('search memakai debounce: ketikan cepat hanya satu request',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();
    expect(h.requests, hasLength(1));

    await tester.enterText(find.byType(TextField), 't');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.enterText(find.byType(TextField), 'tenda ');
    await tester.pump(_debounce - const Duration(milliseconds: 1));
    expect(h.requests, hasLength(1), reason: 'debounce belum selesai');

    await tester.pump(const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    expect(h.requests, hasLength(2));
    expect(h.requests.last['q'], 'tenda');
  });

  testWidgets('submit dari keyboard mengirim search tanpa menunggu debounce',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'bor');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(h.requests.last['q'], 'bor');
    expect(h.requests, hasLength(2));
  });

  testWidgets('tombol hapus mengosongkan teks dan memuat ulang tanpa q',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'tenda');
    await tester.pump(_debounce);
    await tester.pumpAndSettle();
    expect(h.requests.last['q'], 'tenda');

    await tester.tap(find.byTooltip('Hapus pencarian'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, ''), findsOneWidget);
    expect(h.requests.last.containsKey('q'), isFalse);
  });

  testWidgets('chip kategori mengirim nilai API, bukan label', (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();
    expect(h.requests.last['category'], 'sports');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pumpAndSettle();
    expect(h.requests.last.containsKey('category'), isFalse);
  });

  testWidgets('bottom sheet menerapkan kondisi, tersedia, dan urutan',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Semua Kondisi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Baik').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terbaru').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nama A–Z').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(h.requests.last, {
      'condition': 'good',
      'available': 'true',
      'sort': 'name',
    });
    // Badge menunjukkan tiga pengaturan aktif.
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('tombol Reset di sheet mengembalikan nilai default',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();

    expect(h.requests.last, {'sort': 'newest'});
  });

  testWidgets('hasil kosong karena filter menampilkan pesan dan reset',
      (tester) async {
    final h = _Harness((query) async =>
        _ok(query.containsKey('category') ? [] : [sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada barang yang cocok dengan filter.'),
        findsOneWidget);
    expect(find.text('Belum ada barang di katalog.'), findsNothing);

    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();

    expect(h.requests.last, {'sort': 'newest'});
    expect(find.text('Tenda Dome'), findsOneWidget);
    // Teks search ikut dikosongkan.
    expect(find.widgetWithText(TextField, 'abc'), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('mengganti chip tidak menghapus teks yang sedang diketik',
      (tester) async {
    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'sepe');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, 'sepe');
  });

  testWidgets('respons lama yang terlambat tidak menimpa hasil terbaru',
      (tester) async {
    final slow = Completer<http.Response>();
    final h = _Harness((query) {
      if (!query.containsKey('category')) return slow.future;
      return Future.value(_ok([sampleItemJson(name: 'Raket Badminton')]));
    });
    await tester.pumpWidget(h.app);
    await tester.pump();

    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();
    expect(find.text('Raket Badminton'), findsOneWidget);

    // Request pertama baru selesai setelah filter baru sudah tampil.
    slow.complete(_ok([sampleItemJson(name: 'Tenda Dome')]));
    await tester.pumpAndSettle();

    expect(find.text('Raket Badminton'), findsOneWidget);
    expect(find.text('Tenda Dome'), findsNothing);
  });

  testWidgets('filter bar tetap tampil saat error dan coba lagi memakai filter',
      (tester) async {
    var fail = true;
    final h = _Harness((_) async {
      if (fail) return http.Response('', 500);
      return _ok([sampleItemJson()]);
    });
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Olahraga'));
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(h.requests.last['category'], 'sports');
    expect(find.text('Tenda Dome'), findsOneWidget);
  });

  testWidgets('bottom sheet aman dari overflow di layar pendek',
      (tester) async {
    tester.view.physicalSize = const Size(360, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final h = _Harness((_) async => _ok([sampleItemJson()]));
    await tester.pumpWidget(h.app);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Terapkan'), findsOneWidget);
  });
}
