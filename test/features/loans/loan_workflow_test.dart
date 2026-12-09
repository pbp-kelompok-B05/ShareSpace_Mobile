import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/loans/data/loan_service.dart';
import 'package:sharespace_mobile/features/loans/presentation/loan_detail_page.dart';

const loanId = '11111111-1111-4111-8111-111111111111';

// Membuat respons HTTP berisi JSON, seperti respons dari Django.
http.Response jsonResponse(Object body, {int statusCode = 200}) {
  return http.Response(
    jsonEncode(body),
    statusCode,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

// Membuat satu transaksi contoh.
// Setiap tes bisa mengubah status, catatan, dan tindakan yang diizinkan.
Map<String, dynamic> loanJson({
  String status = 'pending',
  String statusLabel = 'Menunggu konfirmasi',
  String notes = 'Catatan awal',
  List<String> actions = const ['edit', 'cancel'],
  String? returnRequestedAt,
}) {
  return {
    'id': loanId,
    'item': 8,
    'item_name': 'Kamera',
    'image_url': '',
    'owner': 10,
    'owner_name': 'Pemilik Kamera',
    'borrower': 20,
    'borrower_name': 'Peminjam Kamera',
    'start_date': '2030-04-10',
    'due_date': '2030-04-12',
    'notes': notes,
    'status': status,
    'status_label': statusLabel,
    'return_requested_at': returnRequestedAt,
    'return_requested': returnRequestedAt != null,
    'contact_url': null,
    'available_actions': actions,
    'created_at': '2030-04-01T08:00:00Z',
    'updated_at': '2030-04-01T08:00:00Z',
  };
}

// Membuka halaman detail dengan client yang disiapkan oleh tes.
Future<void> openDetail(
  WidgetTester tester,
  http.Client client, {
  VoidCallback? onChanged,
}) async {
  // Beri ruang agar tombol di bawah detail bisa ditekan.
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(800, 1600);
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: LoanDetailPage(
        loanId: loanId,
        service: LoanService(client: client),
        onChanged: onChanged,
      ),
    ),
  );

  await tester.pumpAndSettle();
}

// Menekan tombol konfirmasi di dalam dialog.
// Tombol pada halaman detail bisa memiliki tulisan yang sama.
Future<void> confirmAction(WidgetTester tester, String label) async {
  final button = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.widgetWithText(FilledButton, label),
  );

  expect(button, findsOneWidget);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  // TES 1: Filter dan paginasi daftar pemilik barang.
  test('Daftar pemilik mengirim peran, status, dan nomor halaman', () async {
    final requests = <http.Request>[];

    final client = MockClient((request) async {
      requests.add(request);

      return jsonResponse({
        'count': 21,
        'next': null,
        'previous': 'http://localhost/api/loans/?role=lender&page=1',
        'results': [
          loanJson(actions: ['approve', 'reject']),
        ],
      });
    });
    addTearDown(client.close);

    final service = LoanService(client: client);

    final page = await service.fetchLoans(
      role: LoanRole.lender,
      status: 'pending',
      page: 2,
    );

    // Pastikan Flutter mengirim filter yang dipilih.
    final request = requests.single;
    expect(request.method, 'GET');
    expect(request.url.path, endsWith('/api/loans/'));
    expect(request.url.queryParameters, {
      'role': 'lender',
      'status': 'pending',
      'page': '2',
    });

    // Pastikan respons Django berhasil dibaca.
    expect(page.count, 21);
    expect(page.previous, isNotNull);
    expect(page.next, isNull);
    expect(page.results.single.itemName, 'Kamera');
    expect(page.results.single.availableActions, ['approve', 'reject']);
  });

  // TES 2–7: Setiap tindakan harus mengirim POST ke endpoint yang benar.
  const actionPaths = {
    LoanAction.cancel: 'cancel',
    LoanAction.approve: 'approve',
    LoanAction.reject: 'reject',
    LoanAction.markBorrowed: 'mark-borrowed',
    LoanAction.requestReturn: 'request-return',
    LoanAction.complete: 'complete',
  };

  for (final entry in actionPaths.entries) {
    test('${entry.key.name} mengirim POST ke ${entry.value}/', () async {
      final requests = <http.Request>[];

      final client = MockClient((request) async {
        requests.add(request);
        return jsonResponse({});
      });
      addTearDown(client.close);

      final service = LoanService(client: client);
      await service.performAction(loanId, entry.key);

      // .single memastikan hanya ada satu request.
      final request = requests.single;
      expect(request.method, 'POST');
      expect(
        request.url.path,
        endsWith('/api/loans/$loanId/${entry.value}/'),
      );
    });
  }

  // TES 8: Edit catatan dari halaman detail.
  testWidgets('Edit mengirim PATCH dan menampilkan catatan terbaru', (
    tester,
  ) async {
    var savedNotes = 'Catatan awal';
    var detailReads = 0;
    var listRefreshes = 0;
    final patches = <http.Request>[];

    final client = MockClient((request) async {
      if (request.method == 'GET') {
        detailReads++;
        return jsonResponse(loanJson(notes: savedNotes));
      }

      if (request.method == 'PATCH') {
        patches.add(request);

        final body = jsonDecode(request.body) as Map<String, dynamic>;
        savedNotes = body['notes'] as String;

        return jsonResponse(loanJson(notes: savedNotes));
      }

      return jsonResponse({'detail': 'Method tidak sesuai'}, statusCode: 405);
    });
    addTearDown(client.close);

    await openDetail(
      tester,
      client,
      onChanged: () {
        listRefreshes++;
      },
    );

    // Buka form dan periksa catatan yang sudah tersimpan.
    await tester.tap(find.text('Edit pengajuan'));
    await tester.pumpAndSettle();

    final notesField = find.byType(TextField);
    expect(tester.widget<TextField>(notesField).controller?.text, 'Catatan awal');

    // Ubah hanya catatan. Tanggal lama harus tetap dikirim dengan benar.
    await tester.enterText(notesField, 'Untuk praktikum fotografi');
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();

    final patch = patches.single;
    expect(patch.url.path, endsWith('/api/loans/$loanId/'));
    expect(jsonDecode(patch.body), {
      'start_date': '2030-04-10',
      'due_date': '2030-04-12',
      'notes': 'Untuk praktikum fotografi',
    });

    expect(find.text('Detail Peminjaman'), findsOneWidget);
    expect(find.text('Untuk praktikum fotografi'), findsOneWidget);
    expect(detailReads, 2); // Saat dibuka dan setelah disimpan.
    expect(listRefreshes, 1);
  });

  // TES 9: Pengguna membatalkan dialog, lalu mengalami konflik status.
  testWidgets('Pembatalan meminta konfirmasi dan menangani konflik 409', (
    tester,
  ) async {
    var approvedByOwner = false;
    var cancelRequests = 0;

    final client = MockClient((request) async {
      if (request.method == 'GET') {
        if (approvedByOwner) {
          return jsonResponse(
            loanJson(
              status: 'approved',
              statusLabel: 'Disetujui',
              actions: [],
            ),
          );
        }

        return jsonResponse(loanJson());
      }

      if (request.method == 'POST' &&
          request.url.path.endsWith('/$loanId/cancel/')) {
        cancelRequests++;

        // Pemilik sudah menyetujui pengajuan dari perangkat lain.
        approvedByOwner = true;
        return jsonResponse(
          {'detail': 'Status transaksi sudah berubah.'},
          statusCode: 409,
        );
      }

      return jsonResponse({'detail': 'Endpoint tidak sesuai'}, statusCode: 404);
    });
    addTearDown(client.close);

    await openDetail(tester, client);

    // Pilih Kembali. Flutter belum boleh mengirim pembatalan.
    await tester.tap(find.text('Batalkan pengajuan'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Kembali'));
    await tester.pumpAndSettle();

    expect(cancelRequests, 0);
    expect(find.text('Edit pengajuan'), findsOneWidget);

    // Buka dialog lagi. Kali ini pengguna mengonfirmasi.
    await tester.tap(find.text('Batalkan pengajuan'));
    await tester.pumpAndSettle();
    await confirmAction(tester, 'Batalkan pengajuan');

    // Setelah 409, detail dimuat ulang dan tombol lama menghilang.
    expect(cancelRequests, 1);
    expect(find.text('Disetujui'), findsOneWidget);
    expect(find.text('Edit pengajuan'), findsNothing);
    expect(find.text('Batalkan pengajuan'), findsNothing);
  });

  // TES 10: Peminjam mengajukan pengembalian.
  testWidgets('Pengajuan pengembalian tetap berstatus sedang dipinjam', (
    tester,
  ) async {
    String? returnRequestedAt;
    var returnRequests = 0;

    final client = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path.endsWith('/$loanId/request-return/')) {
        returnRequests++;
        returnRequestedAt = '2030-04-12T09:00:00Z';
      } else if (request.method != 'GET' ||
          !request.url.path.endsWith('/$loanId/')) {
        return jsonResponse(
          {'detail': 'Endpoint tidak sesuai'},
          statusCode: 404,
        );
      }

      return jsonResponse(
        loanJson(
          status: 'borrowed',
          statusLabel: 'Sedang dipinjam',
          actions: returnRequestedAt == null ? ['request_return'] : [],
          returnRequestedAt: returnRequestedAt,
        ),
      );
    });
    addTearDown(client.close);

    await openDetail(tester, client);

    expect(find.text('Ajukan pengembalian'), findsOneWidget);
    expect(find.text('Konfirmasi pengembalian'), findsNothing);
    expect(find.text('Pengembalian diajukan pada'), findsNothing);

    await tester.tap(find.text('Ajukan pengembalian'));
    await tester.pumpAndSettle();

    // Membuka dialog saja belum boleh mengirim request.
    expect(returnRequests, 0);

    await confirmAction(tester, 'Ajukan pengembalian');

    // Pengembalian sudah diajukan, tetapi pemilik belum menerima barang.
    expect(returnRequests, 1);
    expect(find.text('Sedang dipinjam'), findsOneWidget);
    expect(find.text('Pengembalian diajukan pada'), findsOneWidget);
    expect(find.text('Ajukan pengembalian'), findsNothing);
    expect(find.text('Selesai'), findsNothing);
  });

  // TES 11: Pemilik mengonfirmasi bahwa barang sudah diterima kembali.
  testWidgets('Konfirmasi pengembalian mengubah status menjadi selesai', (
    tester,
  ) async {
    var completed = false;
    var completeRequests = 0;

    final client = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path.endsWith('/$loanId/complete/')) {
        completeRequests++;
        completed = true;
      } else if (request.method != 'GET' ||
          !request.url.path.endsWith('/$loanId/')) {
        return jsonResponse(
          {'detail': 'Endpoint tidak sesuai'},
          statusCode: 404,
        );
      }

      return jsonResponse(
        loanJson(
          status: completed ? 'completed' : 'borrowed',
          statusLabel: completed ? 'Selesai' : 'Sedang dipinjam',
          actions: completed ? [] : ['complete'],
          returnRequestedAt: '2030-04-12T09:00:00Z',
        ),
      );
    });
    addTearDown(client.close);

    await openDetail(tester, client);

    expect(find.text('Pengembalian diajukan pada'), findsOneWidget);
    expect(find.text('Konfirmasi pengembalian'), findsOneWidget);
    expect(find.text('Ajukan pengembalian'), findsNothing);

    await tester.tap(find.text('Konfirmasi pengembalian'));
    await tester.pumpAndSettle();

    expect(completeRequests, 0);

    await confirmAction(tester, 'Konfirmasi pengembalian');

    expect(completeRequests, 1);
    expect(find.text('Selesai'), findsOneWidget);
    expect(find.text('Sedang dipinjam'), findsNothing);
    expect(find.text('Konfirmasi pengembalian'), findsNothing);
  });
}
