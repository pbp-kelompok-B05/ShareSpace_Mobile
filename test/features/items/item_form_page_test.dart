import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/item_form_page.dart';

import 'item_test.dart' show sampleItemJson;

const _validDescription = 'Tenda kapasitas empat orang, kondisi bagus.';

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ItemService _service(MockClientHandler handler) =>
    ItemService(client: MockClient(handler), baseUrl: 'http://test.local');

/// Layar tinggi agar seluruh form terlihat tanpa scroll.
void _tallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// Buka form lewat Navigator.push dari halaman induk, agar hasil pop terbaca.
class _Opened {
  Item? result;
  bool popped = false;
}

Future<_Opened> _open(
  WidgetTester tester,
  ItemService service, {
  Item? item,
}) async {
  final opened = _Opened();
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              opened.result = await Navigator.of(context).push<Item>(
                MaterialPageRoute(
                  builder: (_) => ItemFormPage(service: service, item: item),
                ),
              );
              opened.popped = true;
            },
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  ));
  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
  return opened;
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

Future<void> _pick(WidgetTester tester, String label, String option) async {
  await tester.tap(find.widgetWithText(DropdownButtonFormField<String>, label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> _fillValid(WidgetTester tester) async {
  await tester.enterText(_field('Nama barang'), 'Tenda Dome');
  await tester.enterText(_field('Deskripsi'), _validDescription);
  await _pick(tester, 'Kategori', 'Outdoor & Camping');
  await _pick(tester, 'Kondisi', 'Baik');
}

void main() {
  group('mode tambah', () {
    testWidgets('form kosong; submit menampilkan semua error tanpa request',
        (tester) async {
      _tallScreen(tester);
      var requests = 0;
      await _open(tester, _service((_) async {
        requests++;
        return _json(sampleItemJson(), 201);
      }));

      expect(find.text('Tambah Barang'), findsOneWidget);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama barang wajib diisi.'), findsOneWidget);
      expect(find.text('Deskripsi wajib diisi.'), findsOneWidget);
      expect(find.text('Pilih kategori.'), findsOneWidget);
      expect(find.text('Pilih kondisi barang.'), findsOneWidget);
      expect(requests, 0);
    });

    testWidgets('validasi langsung saat mengetik, tanpa menunggu submit',
        (tester) async {
      _tallScreen(tester);
      await _open(tester, _service((_) async => _json(sampleItemJson(), 201)));

      await tester.enterText(_field('Nama barang'), 'ab');
      await tester.pumpAndSettle();
      expect(find.text('Nama barang minimal 3 karakter.'), findsOneWidget);

      await tester.enterText(_field('Deskripsi'), 'terlalu pendek');
      await tester.pumpAndSettle();
      expect(find.text('Deskripsi minimal 20 karakter.'), findsOneWidget);

      await tester.enterText(_field('URL foto (opsional)'), 'ftp://e.com/a');
      await tester.pumpAndSettle();
      expect(find.text('URL foto harus diawali http:// atau https://.'),
          findsOneWidget);
    });

    testWidgets('URL foto kosong tidak menjadi error', (tester) async {
      _tallScreen(tester);
      await _open(tester, _service((_) async => _json(sampleItemJson(), 201)));

      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('URL foto harus'), findsNothing);
    });

    testWidgets('sukses: kirim POST dengan nilai API lalu menutup form',
        (tester) async {
      _tallScreen(tester);
      late http.Request sent;
      final opened = await _open(tester, _service((request) async {
        sent = request;
        return _json(sampleItemJson(id: 77), 201);
      }));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(sent.method, 'POST');
      expect(jsonDecode(sent.body), {
        'name': 'Tenda Dome',
        'description': _validDescription,
        'category': 'outdoor',
        'condition': 'good',
        'image_url': '',
      });
      expect(opened.popped, isTrue);
      expect(opened.result?.id, 77);
    });

    testWidgets('tombol nonaktif dan spinner selama request; tidak kirim dua kali',
        (tester) async {
      _tallScreen(tester);
      final completer = Completer<http.Response>();
      var requests = 0;
      final opened = await _open(tester, _service((_) {
        requests++;
        return completer.future;
      }));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pump();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(find.byType(TextField).first).enabled,
          isFalse);
      expect(requests, 1);

      completer.complete(_json(sampleItemJson(), 201));
      await tester.pumpAndSettle();
      expect(requests, 1);
      expect(opened.popped, isTrue);
    });

    testWidgets('error 400 tampil di bawah field dan hilang saat field diedit',
        (tester) async {
      _tallScreen(tester);
      final opened = await _open(tester, _service((_) async => _json({
            'name': ['Nama sudah dipakai.'],
            'image_url': ['Masukkan URL yang valid.'],
          }, 400)));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Nama sudah dipakai.'), findsOneWidget);
      expect(find.text('Masukkan URL yang valid.'), findsOneWidget);
      expect(opened.popped, isFalse);
      // Tombol aktif lagi agar user bisa memperbaiki.
      expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull);

      await tester.enterText(_field('Nama barang'), 'Tenda Dome 2');
      await tester.pumpAndSettle();

      expect(find.text('Nama sudah dipakai.'), findsNothing);
      expect(find.text('Masukkan URL yang valid.'), findsOneWidget);
    });

    testWidgets('error pada field di luar form tampil sebagai SnackBar',
        (tester) async {
      _tallScreen(tester);
      await _open(tester, _service((_) async => _json({
            'owner': ['Pemilik tidak valid.'],
          }, 400)));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Pemilik tidak valid.'), findsOneWidget);
    });

    testWidgets('403 anonim menampilkan pesan login dan tetap di form',
        (tester) async {
      _tallScreen(tester);
      final opened = await _open(tester, _service((_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 403)));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Silakan login terlebih dahulu.'), findsOneWidget);
      expect(find.text('Tambah Barang'), findsOneWidget);
      expect(opened.popped, isFalse);
    });

    testWidgets('gangguan jaringan menampilkan pesan dan isian tetap ada',
        (tester) async {
      _tallScreen(tester);
      await _open(tester, _service(
        (_) async => throw http.ClientException('putus'),
      ));

      await _fillValid(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
      expect(find.text('Tenda Dome'), findsOneWidget);
    });
  });

  group('mode edit', () {
    final item = Item.fromJson(sampleItemJson(id: 1));

    testWidgets('terisi dari barang dan mengirim PATCH ke detail',
        (tester) async {
      _tallScreen(tester);
      late http.Request sent;
      final opened = await _open(
        tester,
        _service((request) async {
          sent = request;
          return _json(sampleItemJson(id: 1, name: 'Tenda Baru'), 200);
        }),
        item: item,
      );

      expect(find.text('Edit Barang'), findsOneWidget);
      expect(find.text('Tenda Dome'), findsOneWidget);
      expect(find.text(_validDescription), findsOneWidget);
      expect(find.text('Outdoor & Camping'), findsOneWidget);
      expect(find.text('Baik'), findsOneWidget);

      await tester.enterText(_field('Nama barang'), 'Tenda Baru');
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(sent.method, 'PATCH');
      expect(sent.url.path, '/api/v1/items/1/');
      expect(jsonDecode(sent.body)['name'], 'Tenda Baru');
      expect(opened.result?.name, 'Tenda Baru');
    });

    testWidgets('403 barang dipinjam menampilkan alasan dari server',
        (tester) async {
      _tallScreen(tester);
      await _open(
        tester,
        _service((_) async => _json({
              'detail':
                  'Barang sedang dipinjam sehingga tidak dapat diubah atau dihapus.',
            }, 403)),
        item: item,
      );

      await tester.enterText(_field('Nama barang'), 'Tenda Baru');
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('sedang dipinjam'), findsOneWidget);
    });

    testWidgets('nilai kategori tak dikenal dari server tidak membuat error',
        (tester) async {
      _tallScreen(tester);
      final odd = Item.fromJson(sampleItemJson()..['category'] = 'aneh');
      await _open(tester, _service((_) async => _json({}, 200)), item: odd);

      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih kategori.'), findsOneWidget);
    });
  });

  group('keluar dari form', () {
    testWidgets('tanpa perubahan langsung keluar', (tester) async {
      _tallScreen(tester);
      final opened =
          await _open(tester, _service((_) async => _json({}, 200)));

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Buang perubahan?'), findsNothing);
      expect(opened.popped, isTrue);
    });

    testWidgets('dengan perubahan meminta konfirmasi', (tester) async {
      _tallScreen(tester);
      final opened =
          await _open(tester, _service((_) async => _json({}, 200)));
      await tester.enterText(_field('Nama barang'), 'Tenda');
      await tester.pump();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsOneWidget);

      await tester.tap(find.text('Lanjut mengisi'));
      await tester.pumpAndSettle();
      expect(find.text('Buang perubahan?'), findsNothing);
      expect(find.text('Tambah Barang'), findsOneWidget);
      expect(opened.popped, isFalse);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buang'));
      await tester.pumpAndSettle();
      expect(opened.popped, isTrue);
      expect(opened.result, isNull);
    });

    testWidgets('mengubah lalu mengembalikan isian ke awal tidak dianggap berubah',
        (tester) async {
      _tallScreen(tester);
      final opened = await _open(
        tester,
        _service((_) async => _json({}, 200)),
        item: Item.fromJson(sampleItemJson(id: 1)),
      );

      await tester.enterText(_field('Nama barang'), 'Lain');
      await tester.pump();
      await tester.enterText(_field('Nama barang'), 'Tenda Dome');
      await tester.pump();
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Buang perubahan?'), findsNothing);
      expect(opened.popped, isTrue);
    });
  });

  testWidgets('aman dari overflow di layar kecil dengan keyboard terbuka',
      (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 220);
    addTearDown(tester.view.reset);

    await _open(tester, _service((_) async => _json({}, 200)));
    await tester.tap(find.byType(TextField).first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    // Tombol Simpan tetap bisa dijangkau lewat scroll.
    await tester.ensureVisible(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
