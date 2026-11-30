import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../config/api_config.dart';
import 'item.dart';
import 'item_draft.dart';
import 'item_options.dart';

/// Kegagalan pemanggilan API dengan pesan yang siap ditampilkan.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Respons 400 pada operasi tulis: error validasi per field dari DRF,
/// mis. `{"name": ["pesan"]}`. [message] berisi error umum (non_field/detail).
class ValidationException extends ApiException {
  const ValidationException(super.message, {this.fieldErrors = const {}})
      : super(statusCode: 400);

  /// Nama field JSON -> daftar pesan.
  final Map<String, List<String>> fieldErrors;
}

/// Filter katalog; nama parameter sama dengan `CatalogFilterForm` di Django.
class ItemFilter {
  const ItemFilter({
    this.query = '',
    this.category = '',
    this.condition = '',
    this.availableOnly = false,
    this.sort = defaultSort,
  });

  final String query;
  final String category;
  final String condition;
  final bool availableOnly;
  final String sort;

  ItemFilter copyWith({
    String? query,
    String? category,
    String? condition,
    bool? availableOnly,
    String? sort,
  }) =>
      ItemFilter(
        query: query ?? this.query,
        category: category ?? this.category,
        condition: condition ?? this.condition,
        availableOnly: availableOnly ?? this.availableOnly,
        sort: sort ?? this.sort,
      );

  /// Ada filter yang mempersempit hasil (urutan tidak dihitung),
  /// seperti `has_filters()` di backend. Dipakai untuk pesan keadaan kosong.
  bool get isFiltered =>
      query.trim().isNotEmpty ||
      category.isNotEmpty ||
      condition.isNotEmpty ||
      availableOnly;

  /// Jumlah pengaturan di bottom sheet yang tidak default (untuk badge).
  int get sheetActiveCount =>
      (condition.isNotEmpty ? 1 : 0) +
      (availableOnly ? 1 : 0) +
      (sort != defaultSort ? 1 : 0);

  Map<String, String> toQuery() => {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        if (category.isNotEmpty) 'category': category,
        if (condition.isNotEmpty) 'condition': condition,
        if (availableOnly) 'available': 'true',
        'sort': sort,
      };
}

/// Lapisan data Modul 2: memanggil endpoint DRF dan mengubah JSON jadi model.
class ItemService {
  ItemService({
    http.Client? client,
    String? baseUrl,
    Duration? timeout,
    this.writeHeaders,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final String _baseUrl;
  final Duration _timeout;

  /// Header tambahan untuk request tulis (cookie sesi dan `X-CSRFToken`).
  /// Disuntikkan dari luar agar cara login bisa diganti tanpa mengubah service.
  final Future<Map<String, String>> Function()? writeHeaders;

  Uri get _collectionUri => Uri.parse('$_baseUrl${ApiConfig.itemsPath}');

  Uri _detailUri(int id) => Uri.parse('$_baseUrl${ApiConfig.itemsPath}$id/');

  /// GET /api/v1/items/ (publik, respons berupa array JSON).
  Future<List<Item>> fetchItems([ItemFilter filter = const ItemFilter()]) async {
    final uri = _collectionUri.replace(queryParameters: filter.toQuery());
    final data = await _send('GET', uri);
    try {
      return (data as List<dynamic>)
          .map((e) => Item.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } on Object {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  /// GET /api/v1/items/{id}/ (publik, respons berupa satu objek JSON).
  /// Barang yang sudah dihapus menghasilkan 404.
  Future<Item> fetchItem(int id) async {
    final data = await _send('GET', _detailUri(id));
    return _parseItem(data);
  }

  /// POST /api/v1/items/ (butuh login). Pemilik diisi server dari sesi.
  /// Respons 201 berisi barang yang baru dibuat.
  Future<Item> createItem(ItemDraft draft) async {
    final data = await _send(
      'POST',
      _collectionUri,
      body: draft.toJson(),
      okStatuses: const {201},
    );
    return _parseItem(data);
  }

  /// PATCH /api/v1/items/{id}/ (pemilik atau admin, barang tidak sedang dipinjam).
  Future<Item> updateItem(int id, ItemDraft draft) async {
    final data = await _send('PATCH', _detailUri(id), body: draft.toJson());
    return _parseItem(data);
  }

  /// DELETE /api/v1/items/{id}/ (pemilik atau admin, barang tidak sedang
  /// dipinjam). Soft delete di server; sukses berupa 204 tanpa body.
  Future<void> deleteItem(int id) async {
    await _send('DELETE', _detailUri(id), okStatuses: const {204});
  }

  Item _parseItem(Object? data) {
    try {
      return Item.fromJson(data as Map<String, dynamic>);
    } on Object {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  /// Kirim request, periksa status, lalu kembalikan JSON hasil decode.
  /// Semua kegagalan dijadikan [ApiException] dengan pesan siap tampil; 400
  /// pada operasi tulis menjadi [ValidationException].
  Future<Object?> _send(
    String method,
    Uri uri, {
    Object? body,
    Set<int> okStatuses = const {200},
  }) async {
    final headers = {'Accept': 'application/json'};
    if (method != 'GET') {
      headers['Content-Type'] = 'application/json; charset=utf-8';
      final extra = await writeHeaders?.call();
      if (extra != null) headers.addAll(extra);
    }
    final encoded = body == null ? null : jsonEncode(body);

    final http.Response response;
    try {
      final Future<http.Response> call = switch (method) {
        'POST' => _client.post(uri, headers: headers, body: encoded),
        'PATCH' => _client.patch(uri, headers: headers, body: encoded),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => _client.get(uri, headers: headers),
      };
      response = await call.timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Server terlalu lama merespons. Coba lagi.');
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    }

    if (!okStatuses.contains(response.statusCode)) {
      if (response.statusCode == 400 && method != 'GET') {
        throw _validationError(response);
      }
      throw ApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }
    // 204 No Content tidak punya body; jangan di-decode.
    if (response.statusCode == 204) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ApiException('Respons server tidak dapat dibaca.');
    }
  }

  /// Ubah body 400 `{"field": ["pesan"], "detail": "..."}` menjadi
  /// [ValidationException]. Body yang bukan objek JSON menjadi error umum.
  ApiException _validationError(http.Response response) {
    final Object? body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      return ApiException(_errorMessage(response), statusCode: 400);
    }
    if (body is! Map<String, dynamic>) {
      return ApiException(_errorMessage(response), statusCode: 400);
    }
    final fieldErrors = <String, List<String>>{};
    final general = <String>[];
    body.forEach((key, value) {
      final messages = switch (value) {
        final List<dynamic> list => list.map((e) => e.toString()).toList(),
        final String text => [text],
        _ => const <String>[],
      };
      if (messages.isEmpty) return;
      if (key == 'detail' || key == 'non_field_errors') {
        general.addAll(messages);
      } else {
        fieldErrors[key] = messages;
      }
    });
    return ValidationException(
      general.isEmpty ? 'Periksa kembali isian formulir.' : general.join(' '),
      fieldErrors: fieldErrors,
    );
  }

  /// Pesan siap tampil per status. `detail` dari server dipakai bila ada,
  /// kecuali pesan bawaan DRF berbahasa Inggris yang diganti pesan Indonesia.
  String _errorMessage(http.Response response) {
    String? detail;
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic> && body['detail'] is String) {
        detail = body['detail'] as String;
      }
    } on Object {
      // Body bukan JSON (mis. halaman error HTML); pakai pesan umum.
    }
    final status = response.statusCode;
    if (status == 403) {
      // DRF SessionAuthentication membalas 403 (bukan 401) untuk user anonim.
      if (detail == null || detail.startsWith('Authentication credentials')) {
        return 'Silakan login terlebih dahulu.';
      }
      if (detail.startsWith('CSRF')) {
        return 'Sesi tidak valid atau sudah kedaluwarsa. Silakan login ulang.';
      }
      return detail;
    }
    return switch (status) {
      404 => 'Data tidak ditemukan.',
      405 => 'Tindakan ini tidak diizinkan.',
      429 => 'Terlalu banyak permintaan. Coba lagi sebentar lagi.',
      _ when detail != null => detail,
      >= 500 => 'Terjadi gangguan pada server. Coba lagi nanti.',
      _ => 'Permintaan gagal (kode $status).',
    };
  }

  void dispose() => _client.close();
}
