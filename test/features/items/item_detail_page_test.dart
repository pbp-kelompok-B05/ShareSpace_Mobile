import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/features/items/presentation/item_detail_page.dart';
import 'package:sharespace_mobile/features/items/presentation/item_widgets.dart';
import 'package:sharespace_mobile/features/items/presentation/items_page.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ItemService _service(MockClientHandler handler) =>
    ItemService(client: MockClient(handler), baseUrl: 'http://test.local');

Widget _detail(ItemService service, [Item? item]) => MaterialApp(
      home: ItemDetailPage(
        item: item ?? Item.fromJson(sampleItemJson(id: 1)),
        service: service,
      ),
    );

void main() {
  test('formatDate memakai nama bulan Indonesia', () {
    expect(formatDate(DateTime(2026, 11, 1)), '1 November 2026');
    expect(formatDate(DateTime(2026, 8, 17)), '17 Agustus 2026');
  });

  testWidgets('menampilkan data awal saat memuat, lalu data terbaru',
      (tester) async {
    final completer = Completer<http.Response>();
    late Uri requested;
    await tester.pumpWidget(_detail(_service((request) {
      requested = request.url;
      return completer.future;
    })));

    // Data dari daftar langsung terlihat, ditambah indikator memuat.
    expect(find.text('Tenda Dome'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    completer.complete(_json(sampleItemJson(id: 1, name: 'Tenda Dome XL')));
    await tester.pumpAndSettle();

    expect(requested.path, '/api/v1/items/1/');
    expect(find.text('Tenda Dome XL'), findsOneWidget);
    expect(find.text('Tenda Dome'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('menampilkan seluruh informasi barang', (tester) async {
    await tester.pumpWidget(
      _detail(_service((_) async => _json(sampleItemJson(id: 1)))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Detail Barang'), findsOneWidget);
    expect(find.text('Tersedia'), findsOneWidget);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(find.text('Outdoor & Camping · Baik'), findsOneWidget);
    expect(find.text('Tenda kapasitas empat orang, kondisi bagus.'),
        findsOneWidget);
    expect(find.text('Pemilik: budi'), findsOneWidget);
    expect(find.textContaining('November 2026'), findsOneWidget);
    // Barang tersedia: tidak ada keterangan dipinjam.
    expect(find.textContaining('sedang dipinjam'), findsNothing);
  });

  testWidgets('barang tidak terverifikasi tidak menampilkan chip',
      (tester) async {
    final json = sampleItemJson(id: 1)..['is_verified'] = false;
    await tester.pumpWidget(_detail(_service((_) async => _json(json))));
    await tester.pumpAndSettle();

    expect(find.text('Terverifikasi'), findsNothing);
  });

  testWidgets('barang dipinjam menampilkan badge dan alasannya',
      (tester) async {
    await tester.pumpWidget(_detail(_service(
      (_) async => _json(sampleItemJson(id: 1, isAvailable: false)),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Sedang Dipinjam'), findsOneWidget);
    expect(find.textContaining('belum bisa diedit atau dihapus'),
        findsOneWidget);
  });

  testWidgets('foto kosong memakai ikon placeholder kategori', (tester) async {
    await tester.pumpWidget(
      _detail(_service((_) async => _json(sampleItemJson(id: 1)))),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(categoryIcon('outdoor')), findsOneWidget);
    expect(find.bySemanticsLabel('Foto Tenda Dome'), findsOneWidget);
  });

  testWidgets('gagal memuat: data awal tetap tampil, banner dengan coba lagi',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_detail(_service((_) async {
      calls++;
      if (calls == 1) return http.Response('', 500);
      return _json(sampleItemJson(id: 1, name: 'Tenda Dome Baru'));
    })));
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat data terbaru'), findsOneWidget);
    expect(find.textContaining('gangguan pada server'), findsOneWidget);
    expect(find.text('Tenda Dome'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.textContaining('Gagal memuat'), findsNothing);
    expect(find.text('Tenda Dome Baru'), findsOneWidget);
  });

  testWidgets('gangguan jaringan menampilkan pesan koneksi', (tester) async {
    await tester.pumpWidget(_detail(_service(
      (_) async => throw http.ClientException('putus'),
    )));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tidak dapat terhubung'), findsOneWidget);
  });

  testWidgets('404 menampilkan halaman tidak ditemukan', (tester) async {
    await tester.pumpWidget(_detail(_service(
      (_) async => _json({'detail': 'Tidak ditemukan.'}, 404),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Barang tidak ditemukan atau sudah dihapus.'),
        findsOneWidget);
    expect(find.text('Kembali ke katalog'), findsOneWidget);
    expect(find.text('Tenda Dome'), findsNothing);
  });

  group('responsif', () {
    Future<void> pumpAt(WidgetTester tester, Size size) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _detail(_service((_) async => _json(sampleItemJson(id: 1)))),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('layar lebar: foto di samping teks', (tester) async {
      await pumpAt(tester, const Size(900, 700));

      final image = tester.getRect(find.byType(ItemImage));
      final title = tester.getTopLeft(find.text('Tenda Dome'));
      expect(title.dx, greaterThan(image.right));
      expect(title.dy, lessThan(image.bottom));
    });

    testWidgets('layar sempit: foto di atas teks', (tester) async {
      await pumpAt(tester, const Size(360, 800));

      final image = tester.getRect(find.byType(ItemImage));
      final title = tester.getTopLeft(find.text('Tenda Dome'));
      expect(title.dy, greaterThanOrEqualTo(image.bottom));
    });

    testWidgets('aman dari overflow di layar kecil dengan font besar',
        (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await pumpAt(tester, const Size(320, 480));

      expect(tester.takeException(), isNull);
    });
  });

  group('dari daftar katalog', () {
    ItemService listService({int detailStatus = 200}) {
      return _service((request) async {
        if (request.url.path == '/api/v1/items/1/') {
          return detailStatus == 200
              ? _json(sampleItemJson(id: 1))
              : _json({'detail': 'Tidak ditemukan.'}, detailStatus);
        }
        return _json([sampleItemJson(id: 1)]);
      });
    }

    Widget listApp(ItemService service) => MaterialApp(
          home: Scaffold(body: ItemsPage(service: service)),
        );

    testWidgets('tap kartu membuka detail, tombol kembali menutupnya',
        (tester) async {
      await tester.pumpWidget(listApp(listService()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Barang'), findsOneWidget);
      expect(find.text('Pemilik: budi'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Detail Barang'), findsNothing);
      expect(find.text('Tenda Dome'), findsOneWidget);
    });

    testWidgets('404 di detail lalu kembali ke katalog', (tester) async {
      await tester.pumpWidget(listApp(listService(detailStatus: 404)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tenda Dome'));
      await tester.pumpAndSettle();
      expect(find.text('Barang tidak ditemukan atau sudah dihapus.'),
          findsOneWidget);

      await tester.tap(find.text('Kembali ke katalog'));
      await tester.pumpAndSettle();
      expect(find.text('Detail Barang'), findsNothing);
      expect(find.byType(ItemsPage), findsOneWidget);
    });
  });
  testWidgets('banner error tampil lewat AnimatedSize dan hilang saat berhasil',
      (tester) async {
    var calls = 0;
    await tester.pumpWidget(_detail(_service((_) async {
      calls++;
      if (calls == 1) return http.Response('', 500);
      return _json(sampleItemJson(id: 1));
    })));
    await tester.pumpAndSettle();

    final banner = find.descendant(
      of: find.byType(AnimatedSize),
      matching: find.textContaining('Gagal memuat data terbaru'),
    );
    expect(banner, findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(banner, findsNothing);
    expect(find.byType(AnimatedSize), findsOneWidget);
  });

  group('visibilitas aksi berdasarkan pemilik', () {
    Widget detailFor({
      int? currentUserId,
      String? currentUsername,
      bool isAuthenticated = true,
      bool isStaff = false,
    }) {
      // sampleItemJson memakai owner id = 7 (budi).
      final item = Item.fromJson(sampleItemJson(id: 1));
      return MaterialApp(
        home: ItemDetailPage(
          item: item,
          service: _service((_) async => _json(sampleItemJson(id: 1))),
          currentUserId: currentUserId,
          currentUsername: currentUsername,
          isAuthenticated: isAuthenticated,
          isStaff: isStaff,
        ),
      );
    }

    testWidgets('non-pemilik tidak melihat tombol edit dan hapus',
        (tester) async {
      await tester.pumpWidget(detailFor(currentUserId: 99));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsNothing);
      expect(find.byTooltip('Hapus barang'), findsNothing);
    });

    testWidgets('pemilik melihat tombol edit dan hapus', (tester) async {
      await tester.pumpWidget(detailFor(currentUserId: 7));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsOneWidget);
      expect(find.byTooltip('Hapus barang'), findsOneWidget);
    });

    testWidgets('non-pemilik berdasarkan username tidak melihat tombol aksi',
        (tester) async {
      await tester.pumpWidget(detailFor(currentUsername: 'siti'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsNothing);
      expect(find.byTooltip('Hapus barang'), findsNothing);
    });

    testWidgets('pemilik berdasarkan username melihat tombol edit dan hapus',
        (tester) async {
      await tester.pumpWidget(detailFor(currentUsername: 'Budi'));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsOneWidget);
      expect(find.byTooltip('Hapus barang'), findsOneWidget);
    });

    testWidgets('staff bukan pemilik tetap melihat tombol edit dan hapus',
        (tester) async {
      await tester.pumpWidget(detailFor(currentUserId: 99, isStaff: true));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsOneWidget);
      expect(find.byTooltip('Hapus barang'), findsOneWidget);
    });

    testWidgets('tamu belum login tidak melihat tombol edit dan hapus',
        (tester) async {
      await tester.pumpWidget(detailFor(isAuthenticated: false));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsNothing);
      expect(find.byTooltip('Hapus barang'), findsNothing);
    });

    testWidgets('tanpa info user tombol tetap tampil (server yang putuskan)',
        (tester) async {
      await tester.pumpWidget(detailFor());
      await tester.pumpAndSettle();

      expect(find.byTooltip('Edit barang'), findsOneWidget);
      expect(find.byTooltip('Hapus barang'), findsOneWidget);
    });
  });
}
