import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';
import 'package:sharespace_mobile/services/auth_api_client.dart';
import 'package:sharespace_mobile/services/auth_state.dart';
import 'package:sharespace_mobile/widgets/app_drawer.dart';
import 'package:sharespace_mobile/widgets/app_shell.dart';
import 'package:sharespace_mobile/widgets/coming_soon_page.dart';

void main() {
  testWidgets('drawer memuat kelima modul dan memanggil onSelect',
      (tester) async {
    AppModule? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        appBar: AppBar(),
        drawer: AppDrawer(
          selected: AppModule.items,
          onSelect: (m) => picked = m,
        ),
        body: const SizedBox(),
      ),
    ));

    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    for (final module in AppModule.values) {
      expect(find.text(module.title), findsOneWidget);
    }

    await tester.tap(find.text(AppModule.loans.title));
    await tester.pumpAndSettle();
    expect(picked, AppModule.loans);
  });

  testWidgets('ComingSoonPage menampilkan judul modul', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: ComingSoonPage(title: 'Review & Laporan'),
    ));
    expect(find.textContaining('Review & Laporan'), findsOneWidget);
    expect(find.textContaining('Segera hadir'), findsOneWidget);
  });

  testWidgets('tombol Masuk di Barang Saya berpindah ke halaman login',
      (tester) async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/mine/')) {
        return http.Response(
          jsonEncode({'detail': 'Authentication credentials were not provided.'}),
          401,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response(
        '[]',
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final itemService = ItemService(
      client: mockClient,
      baseUrl: 'http://test.local',
    );
    final authClient = AuthApiClient(
      client: MockClient((_) async => http.Response('{}', 200)),
      baseUrl: 'http://test.local',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthApiClient>.value(value: authClient),
          ChangeNotifierProvider<AuthState>(
            create: (_) => AuthState(authClient),
          ),
        ],
        child: MaterialApp(home: AppShell(itemService: itemService)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Barang Saya'));
    await tester.pumpAndSettle();

    expect(find.text('Masuk'), findsOneWidget);
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    expect(find.text(AppModule.auth.title), findsOneWidget);
  });

  testWidgets(
      'tamu belum login di AppShell tidak melihat Edit/Hapus di detail dan FAB Tambah barang mengarah ke login',
      (tester) async {
    final sampleItem = {
      'id': 1,
      'name': 'Tenda Dome',
      'description': 'Tenda kapasitas empat orang, kondisi bagus.',
      'category': 'outdoor',
      'category_display': 'Outdoor & Camping',
      'condition': 'good',
      'condition_display': 'Baik',
      'image_url': '',
      'image': 'http://10.0.2.2:8000/static/items/img/placeholders/outdoor.svg',
      'is_available': true,
      'is_verified': true,
      'owner': {'id': 7, 'username': 'budi'},
      'created_at': '2026-11-01T08:30:00+00:00',
    };
    final mockClient = MockClient((request) async {
      if (request.url.path == '/api/v1/items/1/') {
        return http.Response(
          jsonEncode(sampleItem),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }
      return http.Response(
        jsonEncode([sampleItem]),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final itemService = ItemService(
      client: mockClient,
      baseUrl: 'http://test.local',
    );
    final authClient = AuthApiClient(
      client: MockClient((_) async => http.Response('{}', 200)),
      baseUrl: 'http://test.local',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthApiClient>.value(value: authClient),
          ChangeNotifierProvider<AuthState>(
            create: (_) => AuthState(authClient),
          ),
        ],
        child: MaterialApp(home: AppShell(itemService: itemService)),
      ),
    );
    await tester.pumpAndSettle();

    // Buka halaman detail barang sebagai tamu belum login.
    await tester.tap(find.text('Tenda Dome'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit barang'), findsNothing);
    expect(find.byTooltip('Hapus barang'), findsNothing);

    // Kembali ke katalog, lalu tekan FAB Tambah barang.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah barang'));
    await tester.pumpAndSettle();

    expect(
      find.text('Masuk terlebih dahulu untuk menambahkan barang.'),
      findsOneWidget,
    );
    expect(find.text(AppModule.auth.title), findsOneWidget);
  });
}
