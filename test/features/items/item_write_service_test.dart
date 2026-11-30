import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sharespace_mobile/features/items/data/item_draft.dart';
import 'package:sharespace_mobile/features/items/data/item_service.dart';

import 'item_test.dart' show sampleItemJson;

const _draft = ItemDraft(
  name: 'Tenda Dome',
  description: 'Tenda kapasitas empat orang, kondisi bagus.',
  category: 'outdoor',
  condition: 'good',
);

http.Response _json(Object body, int status) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

ItemService _service(
  MockClientHandler handler, {
  Future<Map<String, String>> Function()? writeHeaders,
  Duration? timeout,
}) =>
    ItemService(
      client: MockClient(handler),
      baseUrl: 'http://test.local',
      writeHeaders: writeHeaders,
      timeout: timeout,
    );

/// Jalankan [call] dan kembalikan ApiException yang dilempar.
Future<ApiException> _failure(Future<Object?> Function() call) async {
  try {
    await call();
  } on ApiException catch (e) {
    return e;
  }
  fail('seharusnya melempar ApiException');
}

void main() {
  group('createItem', () {
    test('POST ke daftar dengan body JSON dan membaca respons 201', () async {
      late http.Request sent;
      final service = _service((request) async {
        sent = request;
        return _json(sampleItemJson(id: 9), 201);
      });

      final item = await service.createItem(_draft);

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/items/');
      expect(sent.headers['content-type'], contains('application/json'));
      expect(jsonDecode(sent.body), {
        'name': 'Tenda Dome',
        'description': 'Tenda kapasitas empat orang, kondisi bagus.',
        'category': 'outdoor',
        'condition': 'good',
        'image_url': '',
      });
      expect(item.id, 9);
    });

    test('menyertakan header dari writeHeaders (cookie dan CSRF)', () async {
      late Map<String, String> headers;
      final service = _service(
        (request) async {
          headers = request.headers;
          return _json(sampleItemJson(), 201);
        },
        writeHeaders: () async => {
          'Cookie': 'sessionid=abc; csrftoken=xyz',
          'X-CSRFToken': 'xyz',
        },
      );

      await service.createItem(_draft);

      expect(headers['X-CSRFToken'], 'xyz');
      expect(headers['Cookie'], 'sessionid=abc; csrftoken=xyz');
    });

    test('status 200 bukan hasil yang diharapkan untuk POST', () async {
      final service = _service((_) async => _json(sampleItemJson(), 200));

      final error = await _failure(() => service.createItem(_draft));

      expect(error.statusCode, 200);
    });

    test('400 menjadi ValidationException dengan error per field', () async {
      final service = _service((_) async => _json({
            'name': ['Pastikan nama memiliki minimal 3 karakter.'],
            'category': ['"xyz" bukan pilihan valid.'],
          }, 400));

      final error = await _failure(() => service.createItem(_draft));

      expect(error, isA<ValidationException>());
      final validation = error as ValidationException;
      expect(validation.statusCode, 400);
      expect(validation.fieldErrors.keys, {'name', 'category'});
      expect(validation.fieldErrors['name'],
          ['Pastikan nama memiliki minimal 3 karakter.']);
      expect(validation.message, 'Periksa kembali isian formulir.');
    });

    test('400 dengan detail atau non_field_errors menjadi pesan umum',
        () async {
      final service = _service((_) async => _json({
            'non_field_errors': ['Data tidak konsisten.'],
            'detail': 'Permintaan salah.',
          }, 400));

      final error =
          await _failure(() => service.createItem(_draft)) as ValidationException;

      expect(error.message, 'Data tidak konsisten. Permintaan salah.');
      expect(error.fieldErrors, isEmpty);
    });

    test('400 dengan body bukan JSON menjadi ApiException biasa', () async {
      final service = _service((_) async => http.Response('<html>', 400));

      final error = await _failure(() => service.createItem(_draft));

      expect(error, isNot(isA<ValidationException>()));
      expect(error.statusCode, 400);
    });

    test('403 anonim menjadi pesan login', () async {
      final service = _service((_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 403));

      final error = await _failure(() => service.createItem(_draft));

      expect(error.statusCode, 403);
      expect(error.message, 'Silakan login terlebih dahulu.');
    });

    test('403 tanpa body menjadi pesan login', () async {
      final service = _service((_) async => http.Response('', 403));

      final error = await _failure(() => service.createItem(_draft));

      expect(error.message, 'Silakan login terlebih dahulu.');
    });

    test('403 CSRF menjadi pesan sesi tidak valid', () async {
      final service = _service((_) async =>
          _json({'detail': 'CSRF Failed: CSRF token missing.'}, 403));

      final error = await _failure(() => service.createItem(_draft));

      expect(error.message, contains('login ulang'));
    });

    test('429 dan gangguan server', () async {
      final limited = _service((_) async =>
          _json({'detail': 'Request was throttled.'}, 429));
      final broken = _service((_) async => http.Response('', 503));

      expect((await _failure(() => limited.createItem(_draft))).message,
          contains('Terlalu banyak permintaan'));
      expect((await _failure(() => broken.createItem(_draft))).message,
          contains('gangguan pada server'));
    });

    test('gangguan jaringan dan timeout', () async {
      final offline = _service(
        (_) async => throw http.ClientException('putus'),
      );
      final slow = _service(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 10),
      );

      expect((await _failure(() => offline.createItem(_draft))).message,
          contains('Tidak dapat terhubung'));
      expect((await _failure(() => slow.createItem(_draft))).message,
          contains('terlalu lama'));
    });
  });

  group('updateItem', () {
    test('PATCH ke detail dan membaca respons 200', () async {
      late http.Request sent;
      final service = _service((request) async {
        sent = request;
        return _json(sampleItemJson(id: 5, name: 'Nama Baru'), 200);
      });

      final item = await service.updateItem(5, _draft);

      expect(sent.method, 'PATCH');
      expect(sent.url.path, '/api/v1/items/5/');
      expect(item.name, 'Nama Baru');
    });

    test('403 pemilik memakai detail Indonesia dari server', () async {
      final service = _service((_) async => _json({
            'detail':
                'Hanya pemilik barang atau admin yang dapat mengubah barang ini.',
          }, 403));

      final error = await _failure(() => service.updateItem(5, _draft));

      expect(error.statusCode, 403);
      expect(error.message, contains('Hanya pemilik barang'));
    });

    test('403 barang dipinjam memakai detail dari server', () async {
      final service = _service((_) async => _json({
            'detail':
                'Barang sedang dipinjam sehingga tidak dapat diubah atau dihapus.',
          }, 403));

      final error = await _failure(() => service.updateItem(5, _draft));

      expect(error.message, contains('sedang dipinjam'));
    });

    test('404 dan 405', () async {
      final gone = _service((_) async =>
          _json({'detail': 'No Item matches the given query.'}, 404));
      final notAllowed = _service((_) async =>
          _json({'detail': 'Method "PATCH" not allowed.'}, 405));

      expect((await _failure(() => gone.updateItem(5, _draft))).message,
          'Data tidak ditemukan.');
      expect((await _failure(() => notAllowed.updateItem(5, _draft))).message,
          'Tindakan ini tidak diizinkan.');
    });

    test('400 per field juga berlaku untuk edit', () async {
      final service = _service((_) async => _json({
            'image_url': ['Masukkan URL yang valid.'],
          }, 400));

      final error = await _failure(() => service.updateItem(5, _draft))
          as ValidationException;

      expect(error.fieldErrors['image_url'], ['Masukkan URL yang valid.']);
    });
  });

  group('deleteItem', () {
    test('DELETE ke detail; 204 tanpa body dianggap sukses', () async {
      late http.Request sent;
      final service = _service((request) async {
        sent = request;
        return http.Response('', 204);
      });

      await service.deleteItem(5);

      expect(sent.method, 'DELETE');
      expect(sent.url.path, '/api/v1/items/5/');
    });

    test('menyertakan header dari writeHeaders (cookie dan CSRF)', () async {
      late Map<String, String> headers;
      final service = _service(
        (request) async {
          headers = request.headers;
          return http.Response('', 204);
        },
        writeHeaders: () async => {'X-CSRFToken': 'xyz'},
      );

      await service.deleteItem(5);

      expect(headers['X-CSRFToken'], 'xyz');
    });

    test('status 200 bukan hasil yang diharapkan untuk DELETE', () async {
      final service = _service((_) async => _json({}, 200));

      final error = await _failure(() => service.deleteItem(5));

      expect(error.statusCode, 200);
    });

    test('403 barang dipinjam memakai detail dari server', () async {
      final service = _service((_) async => _json({
            'detail':
                'Barang sedang dipinjam sehingga tidak dapat diubah atau dihapus.',
          }, 403));

      final error = await _failure(() => service.deleteItem(5));

      expect(error.statusCode, 403);
      expect(error.message, contains('sedang dipinjam'));
    });

    test('403 bukan pemilik memakai detail dari server', () async {
      final service = _service((_) async => _json({
            'detail':
                'Hanya pemilik barang atau admin yang dapat mengubah barang ini.',
          }, 403));

      final error = await _failure(() => service.deleteItem(5));

      expect(error.message, contains('Hanya pemilik barang'));
    });

    test('403 anonim menjadi pesan login', () async {
      final service = _service((_) async => _json({
            'detail': 'Authentication credentials were not provided.',
          }, 403));

      final error = await _failure(() => service.deleteItem(5));

      expect(error.message, 'Silakan login terlebih dahulu.');
    });

    test('404, 405, dan 429', () async {
      final gone = _service((_) async =>
          _json({'detail': 'No Item matches the given query.'}, 404));
      final notAllowed = _service((_) async => http.Response('', 405));
      final limited = _service((_) async => http.Response('', 429));

      final notFound = await _failure(() => gone.deleteItem(5));
      expect(notFound.statusCode, 404);
      expect(notFound.message, 'Data tidak ditemukan.');
      expect((await _failure(() => notAllowed.deleteItem(5))).message,
          'Tindakan ini tidak diizinkan.');
      expect((await _failure(() => limited.deleteItem(5))).message,
          contains('Terlalu banyak permintaan'));
    });

    test('gangguan jaringan menjadi ApiException', () async {
      final service = _service(
        (_) async => throw http.ClientException('putus'),
      );

      final error = await _failure(() => service.deleteItem(5));

      expect(error.message, contains('Tidak dapat terhubung'));
    });
  });

  test('request baca tidak memanggil writeHeaders', () async {
    var called = false;
    final service = _service(
      (_) async => _json([sampleItemJson()], 200),
      writeHeaders: () async {
        called = true;
        return {};
      },
    );

    await service.fetchItems();

    expect(called, isFalse);
  });
}
