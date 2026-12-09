import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../config/api_config.dart';
import '../models/cod_location.dart';
import '../models/place.dart';

/// Alias untuk objek JSON. Dipakai agar tidak perlu menulis
/// `Map<String, dynamic>` berulang kali.
typedef CodJson = Map<String, dynamic>;

class CodApiException implements Exception {
  const CodApiException(
    this.statusCode,
    this.message, {
    this.loginRequired = false,
  });

  final int statusCode;
  final String message;
  final bool loginRequired;

  @override
  String toString() => 'CodApiException($statusCode): $message';
}

class CodApiClient {
  CodApiClient({http.Client? client, String? baseUrl, Duration? timeout})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? ApiConfig.baseUrl,
      _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final String baseUrl;
  final Duration _timeout;

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse('$baseUrl$path');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: query);
  }

  /// Membangun ulang alamat halaman berikutnya dari `baseUrl`, karena server
  /// bisa mengirim `next` dengan skema `http` (diblokir Android).
  Uri _nextPageUri(String nextUrl) {
    final parsed = Uri.parse(nextUrl);
    if (parsed.path.isEmpty) return parsed;
    final cleanBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final cleanPath = parsed.path.startsWith('/')
        ? parsed.path
        : '/${parsed.path}';
    final target = Uri.parse('$cleanBase$cleanPath');
    return parsed.hasQuery ? target.replace(query: parsed.query) : target;
  }

  Map<String, String> _headers(String token, {bool jsonBody = false}) {
    final map = <String, String>{'Accept': 'application/json'};
    if (token.trim().isNotEmpty) {
      map['Authorization'] = 'Token ${token.trim()}';
    }
    if (jsonBody) {
      map['Content-Type'] = 'application/json; charset=UTF-8';
    }
    return map;
  }

  List<CodJson> _extractMapList(
    dynamic decoded, {
    required List<String> wrapperKeys,
  }) {
    final List<dynamic> rawItems;
    if (decoded is List) {
      rawItems = decoded;
    } else if (decoded is Map) {
      List<dynamic>? found;
      for (final key in wrapperKeys) {
        if (decoded[key] is List) {
          found = decoded[key] as List<dynamic>;
          break;
        }
      }
      if (found == null) return <CodJson>[];
      rawItems = found;
    } else {
      return <CodJson>[];
    }

    final result = <CodJson>[];
    for (final item in rawItems) {
      if (item is CodJson) {
        result.add(item);
      } else if (item is Map) {
        result.add(CodJson.from(item));
      }
    }
    return result;
  }

  CodJson _extractSingleMap(dynamic decoded, {required String wrapperKey}) {
    if (decoded is Map) {
      final raw = decoded[wrapperKey] is Map
          ? decoded[wrapperKey] as Map
          : decoded;
      return CodJson.from(raw);
    }
    return <String, dynamic>{};
  }

  // --- Lokasi COD ---

  Future<List<CodLocation>> fetchLocations({required String token}) async {
    final res = await _send(
      () => _client.get(
        _uri(ApiConfig.codLocationsPath),
        headers: _headers(token),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final maps = _extractMapList(
      decoded,
      wrapperKeys: const ['results', 'locations'],
    );
    return maps.map(CodLocation.fromJson).toList();
  }

  Future<CodLocation> createLocation({
    required String token,
    required CodLocation location,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(ApiConfig.codLocationsPath),
        headers: _headers(token, jsonBody: true),
        body: jsonEncode(location.toJson()),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final map = _extractSingleMap(decoded, wrapperKey: 'location');
    return CodLocation.fromJson(map);
  }

  Future<CodLocation> updateLocation({
    required String token,
    required String locationId,
    required CodLocation location,
  }) async {
    final res = await _send(
      () => _client.patch(
        _uri(ApiConfig.codLocationDetailPath(locationId)),
        headers: _headers(token, jsonBody: true),
        body: jsonEncode(location.toJson()),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final map = _extractSingleMap(decoded, wrapperKey: 'location');
    return CodLocation.fromJson(map);
  }

  Future<void> deleteLocation({
    required String token,
    required String locationId,
  }) async {
    final res = await _send(
      () => _client.delete(
        _uri(ApiConfig.codLocationDetailPath(locationId)),
        headers: _headers(token),
      ),
    );
    _checkStatus(res);
  }

  // --- Rekomendasi Tempat (Places) ---

  Future<PlacePage> searchPlaces({
    required String token,
    String keyword = '',
    String kind = 'all',
    double? latitude,
    double? longitude,
    int? radius,
    int page = 1,
    int pageSize = 20,
  }) async {
    final query = <String, String>{
      'page': page.toString(),
      'page_size': pageSize.toString(),
    };
    if (keyword.trim().isNotEmpty) {
      query['keyword'] = keyword.trim();
    }
    if (kind.trim().isNotEmpty && kind.trim().toLowerCase() != 'all') {
      query['kind'] = kind.trim();
    }
    if (latitude != null && longitude != null) {
      query['latitude'] = latitude.toString();
      query['longitude'] = longitude.toString();
      if (radius != null) {
        query['radius'] = radius.toString();
      }
    }

    final res = await _send(
      () => _client.get(
        _uri(ApiConfig.codPlacesPath, query),
        headers: _headers(token),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final map = _extractSingleMap(decoded, wrapperKey: 'page');
    return PlacePage.fromJson(map);
  }

  Future<PlacePage> fetchPlacesByUrl({
    required String token,
    required String pageUrl,
  }) async {
    final res = await _send(
      () => _client.get(_nextPageUri(pageUrl), headers: _headers(token)),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    final map = _extractSingleMap(decoded, wrapperKey: 'page');
    return PlacePage.fromJson(map);
  }

  // --- Peminjaman & Jadwal COD ---

  Future<List<CodJson>> fetchLoans({required String token}) async {
    final res = await _send(
      () => _client.get(_uri(ApiConfig.codLoansPath), headers: _headers(token)),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return _extractMapList(decoded, wrapperKeys: const ['results', 'loans']);
  }

  Future<List<CodJson>> fetchSchedulesByLoan({
    required String token,
    required String loanId,
  }) async {
    final res = await _send(
      () => _client.get(
        _uri(ApiConfig.codLoanSchedulesPath(loanId)),
        headers: _headers(token),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return _extractMapList(
      decoded,
      wrapperKeys: const ['results', 'schedules'],
    );
  }

  Future<CodJson> createSchedule({
    required String token,
    required String loanId,
    required CodJson payload,
  }) async {
    final res = await _send(
      () => _client.post(
        _uri(ApiConfig.codLoanSchedulesPath(loanId)),
        headers: _headers(token, jsonBody: true),
        body: jsonEncode(payload),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return _extractSingleMap(decoded, wrapperKey: 'schedule');
  }

  Future<CodJson> updateSchedule({
    required String token,
    required String scheduleId,
    required CodJson payload,
  }) async {
    final res = await _send(
      () => _client.patch(
        _uri(ApiConfig.codScheduleDetailPath(scheduleId)),
        headers: _headers(token, jsonBody: true),
        body: jsonEncode(payload),
      ),
    );
    _checkStatus(res);
    final decoded = jsonDecode(utf8.decode(res.bodyBytes));
    return _extractSingleMap(decoded, wrapperKey: 'schedule');
  }

  Future<void> deleteSchedule({
    required String token,
    required String scheduleId,
  }) async {
    final res = await _send(
      () => _client.delete(
        _uri(ApiConfig.codScheduleDetailPath(scheduleId)),
        headers: _headers(token),
      ),
    );
    _checkStatus(res);
  }

  // --- Helper HTTP & Status ---

  Future<http.Response> _send(Future<http.Response> Function() run) async {
    try {
      return await run().timeout(_timeout);
    } on TimeoutException {
      throw const CodApiException(408, 'Server terlalu lama merespons.');
    } on http.ClientException {
      throw const CodApiException(0, 'Tidak dapat terhubung ke server.');
    }
  }

  void _checkStatus(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;

    String message = 'Permintaan gagal (kode ${res.statusCode}).';
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      if (decoded is Map) {
        if (decoded['message'] is String &&
            (decoded['message'] as String).isNotEmpty) {
          message = decoded['message'] as String;
        } else if (decoded['detail'] is String &&
            (decoded['detail'] as String).isNotEmpty) {
          message = decoded['detail'] as String;
        }
      }
    } on FormatException {
      // Pakai pesan default sesuai status code.
    }

    if (res.statusCode == 401) {
      throw CodApiException(401, message, loginRequired: true);
    }
    if (res.statusCode == 403) {
      throw const CodApiException(
        403,
        'Anda tidak memiliki izin untuk aksi ini.',
      );
    }
    if (res.statusCode == 404) {
      throw const CodApiException(404, 'Data tidak ditemukan.');
    }
    if (res.statusCode == 409) {
      throw const CodApiException(
        409,
        'Lokasi masih digunakan dalam jadwal COD.',
      );
    }
    throw CodApiException(res.statusCode, message);
  }
}
