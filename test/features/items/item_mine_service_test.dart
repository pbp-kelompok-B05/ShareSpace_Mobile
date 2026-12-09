import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';

import 'item_test.dart' show sampleItemJson;

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ItemService _service(
  MockClientHandler handler, {
  Future<Map<String, String>> Function()? authHeaders,
}) =>
    ItemService(
      client: MockClient(handler),
      baseUrl: 'http://test.local',
      authHeaders: authHeaders,
    );

Future<ApiException> _failure(Future<Object?> Function() call) async {
  try {
    await call();
  } on ApiException catch (e) {
    return e;
  }
  fail('seharusnya melempar ApiException');
}

void main() {
  group('fetchMyItems', () {
    test('GET /mine/ dengan filter dan mengurai array JSON', () async {
      late Uri requested;
      final service = _service((request) async {
        requested = request.url;
        return _json([sampleItemJson(id: 1), sampleItemJson(id: 2)], 200);
      });

      final items = await service.fetchMyItems(
        const ItemFilter(query: 'tenda', category: 'outdoor', sort: 'name'),
      );

      expect(requested.path, '/api/v1/items/mine/');
      expect(requested.queryParameters, {
        'q': 'tenda',
        'category': 'outdoor',
        'sort': 'name',
      });
      expect(items.map((e) => e.id), [1, 2]);
    });

    test('membawa header autentikasi walaupun request baca', () async {
      late http.Request sent;
      final service = _service(
        (request) async {
          sent = request;
          return _json([], 200);
        },
        authHeaders: () async => {'Cookie': 'sessionid=abc'},
      );

      await service.fetchMyItems();

      expect(sent.method, 'GET');
      expect(sent.headers['Cookie'], 'sessionid=abc');
      // Request baca tidak mengirim Content-Type.
      expect(sent.headers.containsKey('content-type'), isFalse);
    });

    test('daftar publik tidak membawa header autentikasi', () async {
      var called = false;
      final service = _service(
        (_) async => _json([], 200),
        authHeaders: () async {
          called = true;
          return {};
        },
      );

      await service.fetchItems();

      expect(called, isFalse);
    });

    test('daftar kosong menghasilkan list kosong', () async {
      final service = _service((_) async => _json([], 200));

      expect(await service.fetchMyItems(), isEmpty);
    });

    test('401 tanpa kredensial menandai loginRequired', () async {
      final service = _service((_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 401));

      final error = await _failure(service.fetchMyItems);

      expect(error.statusCode, 401);
      expect(error.loginRequired, isTrue);
      expect(error.message, 'Silakan login terlebih dahulu.');
    });

    test('401 invalid token menandai loginRequired dengan pesan login ulang',
        () async {
      final service = _service((_) async => _json({
            'detail': 'Invalid token.',
          }, 401));

      final error = await _failure(service.fetchMyItems);

      expect(error.statusCode, 401);
      expect(error.loginRequired, isTrue);
      expect(error.message, contains('login ulang'));
    });

    test('403 anonim menandai loginRequired', () async {
      final service = _service((_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 403));

      final error = await _failure(service.fetchMyItems);

      expect(error.statusCode, 403);
      expect(error.loginRequired, isTrue);
      expect(error.message, 'Silakan login terlebih dahulu.');
    });

    test('403 tanpa body juga dianggap perlu login', () async {
      final service = _service((_) async => http.Response('', 403));

      final error = await _failure(service.fetchMyItems);

      expect(error.loginRequired, isTrue);
    });

    test('403 lain (bukan pemilik) bukan loginRequired', () async {
      final service = _service((_) async => _json({
            'detail':
                'Hanya pemilik barang atau admin yang dapat mengubah barang ini.',
          }, 403));

      final error = await _failure(service.fetchMyItems);

      expect(error.loginRequired, isFalse);
      expect(error.message, contains('Hanya pemilik barang'));
    });

    test('error lain bukan loginRequired', () async {
      final service = _service((_) async => http.Response('', 500));

      final error = await _failure(service.fetchMyItems);

      expect(error.loginRequired, isFalse);
      expect(error.message, contains('gangguan pada server'));
    });

    test('gangguan jaringan menjadi ApiException', () async {
      final service = _service(
        (_) async => throw http.ClientException('putus'),
      );

      final error = await _failure(service.fetchMyItems);

      expect(error.message, contains('Tidak dapat terhubung'));
      expect(error.loginRequired, isFalse);
    });

    test('body 200 yang bukan array menjadi ApiException', () async {
      final service = _service((_) async => _json(sampleItemJson(), 200));

      final error = await _failure(service.fetchMyItems);

      expect(error.message, 'Respons server tidak dapat dibaca.');
    });
  });
}
