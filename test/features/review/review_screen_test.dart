import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/features/review/data/review_service.dart';
import 'package:sharespace_mobile/screens/review_screen.dart';
import 'package:sharespace_mobile/services/auth_api_client.dart';
import 'package:sharespace_mobile/services/auth_state.dart';

const _base = 'http://localhost:8000';

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _page(List<Object> rows, {bool hasNext = false}) => {
  'count': rows.length,
  'next': hasNext ? 'next' : null,
  'previous': null,
  'results': rows,
};

final _reputation = {
  'username': 'maxi',
  'average_rating': 4.5,
  'review_count': 2,
  'completed_count': 3,
  'score': 81,
  'level': {'key': 'good', 'label': 'Terpercaya'},
  'distribution': [
    for (var stars = 5; stars >= 1; stars--)
      {
        'stars': stars,
        'count': stars >= 4 ? 1 : 0,
        'percent': stars >= 4 ? 50 : 0,
      },
  ],
};

final _writtenReview = {
  'id': 'r1',
  'loan_id': 'l1',
  'item_name': 'Raket Badminton',
  'reviewer': 'maxi',
  'reviewee': 'azka',
  'reviewer_role': 'borrower',
  'rating': 4,
  'comment': 'Ramah dan tepat waktu.',
  'is_hidden': false,
  'can_edit': true,
  'created_at': '2026-12-01T10:00:00Z',
  'updated_at': '2026-12-01T10:00:00Z',
};

final _report = {
  'id': 'p1',
  'target_type': 'user',
  'target_id': '7',
  'target_label': 'fadhil',
  'reason': 'unresponsive',
  'reason_label': 'Pengguna tidak merespons',
  'description': 'Tidak membalas pesan selama tiga hari berturut-turut.',
  'status': 'pending',
  'status_label': 'Menunggu',
  'admin_note': '',
  'can_edit': true,
  'created_at': '2026-12-02T08:00:00Z',
  'updated_at': '2026-12-02T08:00:00Z',
};

final _choices = {
  'reasons': [
    {'value': 'unresponsive', 'label': 'Pengguna tidak merespons'},
    {'value': 'other', 'label': 'Lainnya'},
  ],
  'statuses': [
    {'value': 'pending', 'label': 'Menunggu'},
    {'value': 'resolved', 'label': 'Selesai'},
  ],
};

/// Backend palsu untuk `/api/review/` yang mencatat setiap request.
class FakeReviewBackend {
  final requests = <http.Request>[];
  List<Object> pending = [
    {
      'loan_id': 'l2',
      'item_name': 'Bor Listrik',
      'counterpart': 'matthew',
      'role': 'borrower',
    },
  ];
  List<Object> written = [_writtenReview];
  List<Object> reports = [_report];
  int? forceStatus;

  late final client = MockClient((request) async {
    requests.add(request);
    if (forceStatus != null) {
      return _json({'detail': 'Token tidak valid.'}, forceStatus!);
    }
    final path = request.url.path.replaceFirst('/api/review/', '');
    final method = request.method;
    switch ((method, path)) {
      case ('GET', 'users/maxi/reputation/'):
        return _json(_reputation);
      case ('GET', 'users/maxi/reviews/'):
        return _json(
          _page([
            {
              'id': 'x1',
              'reviewer': 'taufiq',
              'rating': 5,
              'comment': 'Barang dikembalikan bersih.',
              'created_at': '2026-11-30T10:00:00Z',
            },
          ]),
        );
      case ('GET', 'reviews/pending/'):
        return _json(pending);
      case ('GET', 'reviews/mine/'):
        return _json(
          _page(
            request.url.queryParameters['tab'] == 'received' ? [] : written,
          ),
        );
      case ('POST', 'loans/l2/review/'):
        pending = [];
        return _json({..._writtenReview, 'id': 'r2'}, 201);
      case ('DELETE', 'reviews/r1/'):
        written = [];
        return http.Response('', 204);
      case ('GET', 'reports/choices/'):
        return _json(_choices);
      case ('GET', 'reports/'):
        final status = request.url.queryParameters['status'];
        return _json(_page(status == 'resolved' ? [] : reports));
      case ('POST', 'reports/'):
        return _json({..._report, 'id': 'p2'}, 201);
    }
    return _json({'detail': 'Tidak ditemukan.'}, 404);
  });

  Iterable<String> get calls =>
      requests.map((r) => '${r.method} ${r.url.path}');
}

Future<AuthState> _pump(
  WidgetTester tester,
  FakeReviewBackend backend, {
  bool loggedIn = true,
}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final auth = AuthState(
    AuthApiClient(
      client: MockClient((_) async => http.Response('', 204)),
      baseUrl: _base,
    ),
    initialToken: loggedIn ? 'tok-maxi' : null,
    initialUsername: loggedIn ? 'maxi' : null,
  );
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthState>.value(
      value: auth,
      child: MaterialApp(
        home: Scaffold(
          body: ReviewScreen(
            service: ReviewService(client: backend.client, baseUrl: _base),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(Tab, label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tamu melihat ajakan masuk tanpa memanggil API', (tester) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend, loggedIn: false);

    expect(
      find.text('Masuk untuk melihat reputasi, ulasan, dan laporanmu.'),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Masuk'), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('tab Reputasi menampilkan Trust Score dan ulasan yang diterima', (
    tester,
  ) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend);

    expect(backend.requests.first.headers['Authorization'], 'Token tok-maxi');
    expect(find.byKey(const Key('trust-score')), findsOneWidget);
    expect(find.text('81'), findsOneWidget);
    expect(find.text('Terpercaya'), findsOneWidget);
    expect(find.text('4.5'), findsOneWidget);
    expect(find.text('taufiq'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cek reputasi kosong menampilkan pesan validasi', (tester) async {
    await _pump(tester, FakeReviewBackend());

    await tester.tap(find.byTooltip('Cek reputasi'));
    await tester.pump();

    expect(find.text('Masukkan username yang ingin dicek.'), findsOneWidget);
  });

  testWidgets('beri ulasan: rating wajib, lalu POST dan daftar diperbarui', (
    tester,
  ) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend);
    await _openTab(tester, 'Ulasan');

    expect(find.text('Bor Listrik'), findsOneWidget);
    expect(find.text('Raket Badminton'), findsOneWidget);

    await tester.tap(find.text('Beri Ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();
    expect(find.text('Pilih rating 1 sampai 5 bintang.'), findsOneWidget);
    expect(backend.calls, isNot(contains('POST /api/review/loans/l2/review/')));

    await tester.tap(find.byTooltip('4 bintang'));
    await tester.enterText(find.byType(TextFormField), 'Pemilik ramah.');
    await tester.tap(find.text('Kirim Ulasan'));
    await tester.pumpAndSettle();

    final post = backend.requests.lastWhere((r) => r.method == 'POST');
    expect(jsonDecode(post.body), {'rating': 4, 'comment': 'Pemilik ramah.'});
    expect(find.text('Ulasan berhasil dikirim. Terima kasih!'), findsOneWidget);
    expect(find.text('Bor Listrik'), findsNothing);
  });

  testWidgets('hapus ulasan meminta konfirmasi lalu mengirim DELETE', (
    tester,
  ) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend);
    await _openTab(tester, 'Ulasan');

    await tester.tap(find.byTooltip('Aksi ulasan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus').last);
    await tester.pumpAndSettle();
    expect(find.text('Hapus ulasan?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(backend.calls, contains('DELETE /api/review/reviews/r1/'));
    expect(find.text('Raket Badminton'), findsNothing);
    expect(find.text('Kamu belum menulis ulasan.'), findsOneWidget);
  });

  testWidgets('tab Laporan memfilter status lewat query', (tester) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend);
    await _openTab(tester, 'Laporan');

    expect(find.text('Pengguna tidak merespons'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
    await tester.pumpAndSettle();

    expect(backend.requests.last.url.queryParameters['status'], 'resolved');
    expect(find.textContaining('Belum ada laporan'), findsOneWidget);
  });

  testWidgets('buat laporan memvalidasi input sebelum POST', (tester) async {
    final backend = FakeReviewBackend();
    await _pump(tester, backend);
    await _openTab(tester, 'Laporan');

    await tester.tap(find.text('Buat Laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();
    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Pilih alasan laporan.'), findsOneWidget);
    expect(
      find.textContaining('Deskripsi minimal 20 karakter'),
      findsOneWidget,
    );

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Username'),
      'fadhil',
    );
    await tester.tap(
      find.widgetWithText(DropdownButtonFormField<String>, 'Alasan laporan'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lainnya').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Jelaskan kronologi kejadian secara singkat dan jelas…',
      ),
      'Barang tidak dikembalikan sesuai jadwal COD.',
    );
    await tester.tap(find.text('Kirim Laporan'));
    await tester.pumpAndSettle();

    final post = backend.requests.lastWhere((r) => r.method == 'POST');
    expect(jsonDecode(post.body), {
      'target_type': 'user',
      'target_id': 'fadhil',
      'reason': 'other',
      'description': 'Barang tidak dikembalikan sesuai jadwal COD.',
    });
    expect(
      find.text('Laporan berhasil dikirim dan akan ditinjau admin.'),
      findsOneWidget,
    );
  });

  testWidgets('token kedaluwarsa (401) saat aksi membuat pengguna keluar', (
    tester,
  ) async {
    final backend = FakeReviewBackend();
    final auth = await _pump(tester, backend);
    await _openTab(tester, 'Laporan');

    await tester.tap(find.text('Pengguna tidak merespons'));
    await tester.pumpAndSettle();
    backend.forceStatus = 401;
    await tester.tap(find.text('Batalkan Laporan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Ya, batalkan'));
    await tester.pumpAndSettle();

    expect(find.text('Token tidak valid.'), findsOneWidget);
    expect(auth.isLoggedIn, isFalse);
  });

  for (final size in const [Size(320, 568), Size(360, 640)]) {
    testWidgets(
      'ketiga tab tanpa overflow pada lebar ${size.width.toInt()} px',
      (tester) async {
        final backend = FakeReviewBackend();
        await _pump(tester, backend);
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();

        for (final tab in ['Reputasi', 'Ulasan', 'Laporan']) {
          await _openTab(tester, tab);
          expect(tester.takeException(), isNull, reason: tab);
        }
      },
    );
  }
}
