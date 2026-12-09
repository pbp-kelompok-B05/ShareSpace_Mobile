import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/loans/data/loan_service.dart';

http.Response _json(Object body, {int statusCode = 200}) => http.Response(
  jsonEncode(body),
  statusCode,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _loan() => {
  'id': '11111111-1111-4111-8111-111111111111',
  'item': 8,
  'item_name': 'Kamera',
  'image_url': '',
  'owner': 10,
  'owner_name': 'Pemilik',
  'borrower': 20,
  'borrower_name': 'Peminjam',
  'start_date': '2030-04-10',
  'due_date': '2030-04-12',
  'notes': '',
  'status': 'pending',
  'status_label': 'Menunggu konfirmasi',
  'return_requested_at': null,
  'return_requested': false,
  'contact_url': null,
  'available_actions': ['edit', 'cancel'],
  'created_at': '2030-04-01T08:00:00Z',
  'updated_at': '2030-04-01T08:00:00Z',
};

void main() {
  test('createLoan mengirim body benar dan membaca respons 201', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return _json(_loan(), statusCode: 201);
    });
    addTearDown(client.close);

    final service = LoanService(client: client, token: 'abc');
    final loan = await service.createLoan(
      itemId: 8,
      startDate: DateTime(2030, 4, 10),
      dueDate: DateTime(2030, 4, 12),
      notes: '  catatan  ',
      recaptchaToken: 'rc-token',
    );

    expect(captured.method, 'POST');
    expect(captured.headers['Authorization'], 'Token abc');
    expect(jsonDecode(captured.body), {
      'item': 8,
      'start_date': '2030-04-10',
      'due_date': '2030-04-12',
      'notes': 'catatan',
      'g-recaptcha-response': 'rc-token',
    });
    expect(loan.itemName, 'Kamera');
  });

  test('createLoan menolak token reCAPTCHA kosong tanpa request', () async {
    var called = false;
    final client = MockClient((_) async {
      called = true;
      return _json(_loan(), statusCode: 201);
    });
    final service = LoanService(client: client);

    await expectLater(
      service.createLoan(
        itemId: 8,
        startDate: DateTime(2030, 4, 10),
        dueDate: DateTime(2030, 4, 12),
        notes: '',
        recaptchaToken: ' ',
      ),
      throwsA(isA<LoanApiException>()),
    );
    expect(called, isFalse);
  });

  test('createLoan melaporkan 201 yang tidak terbaca dengan statusCode 201', () async {
    final client = MockClient((_) async => http.Response('bukan json', 201));
    final service = LoanService(client: client);

    await expectLater(
      service.createLoan(
        itemId: 8,
        startDate: DateTime(2030, 4, 10),
        dueDate: DateTime(2030, 4, 12),
        notes: '',
        recaptchaToken: 'rc',
      ),
      throwsA(
        isA<LoanApiException>().having((e) => e.statusCode, 'statusCode', 201),
      ),
    );
  });

  test('createLoan menampilkan pesan validasi dari server', () async {
    final client = MockClient(
      (_) async => _json({
        'start_date': ['Tanggal mulai tidak boleh di masa lalu.'],
      }, statusCode: 400),
    );
    final service = LoanService(client: client);

    await expectLater(
      service.createLoan(
        itemId: 8,
        startDate: DateTime(2020, 1, 1),
        dueDate: DateTime(2020, 1, 2),
        notes: '',
        recaptchaToken: 'rc',
      ),
      throwsA(
        isA<LoanApiException>().having(
          (e) => e.message,
          'message',
          'Tanggal mulai tidak boleh di masa lalu.',
        ),
      ),
    );
  });
}
