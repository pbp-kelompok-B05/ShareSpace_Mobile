import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../config/api_config.dart';
import 'review_models.dart';

/// Galat saat request ke API Review gagal (status non-2xx atau jaringan).
class ReviewApiException implements Exception {
  const ReviewApiException(this.statusCode, this.message);

  /// `0` untuk gangguan jaringan, `408` untuk timeout.
  final int statusCode;
  final String message;

  /// Token tidak berlaku lagi; pengguna perlu masuk ulang.
  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Klien HTTP untuk endpoint `/api/review/` (Modul 5) dengan autentikasi token DRF.
class ReviewService {
  ReviewService({http.Client? client, String? baseUrl, Duration? timeout})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? ApiConfig.baseUrl,
      _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final String baseUrl;
  final Duration _timeout;

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('$baseUrl${ApiConfig.reviewPath}$path')
          .replace(queryParameters: query);

  Map<String, String> _headers(String token, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json; charset=UTF-8',
    'Authorization': 'Token $token',
  };

  // ---------- Reputasi & ulasan ----------

  Future<Reputation> fetchReputation(
    String username, {
    required String token,
  }) async {
    final body = await _get(
      _uri('users/${Uri.encodeComponent(username)}/reputation/'),
      token,
    );
    return Reputation.fromJson(body as Map<String, dynamic>);
  }

  Future<Paginated<ReceivedReview>> fetchReceivedReviews(
    String username, {
    int page = 1,
    required String token,
  }) async {
    final body = await _get(
      _uri('users/${Uri.encodeComponent(username)}/reviews/', {
        'page': '$page',
      }),
      token,
    );
    return Paginated.fromJson(
      body as Map<String, dynamic>,
      ReceivedReview.fromJson,
    );
  }

  Future<Paginated<MyReview>> fetchMyReviews(
    ReviewTab tab, {
    int page = 1,
    required String token,
  }) async {
    final body = await _get(
      _uri('reviews/mine/', {'tab': tab.value, 'page': '$page'}),
      token,
    );
    return Paginated.fromJson(body as Map<String, dynamic>, MyReview.fromJson);
  }

  Future<List<PendingReview>> fetchPendingReviews({
    required String token,
  }) async {
    final body = await _get(_uri('reviews/pending/'), token);
    return body is List
        ? body
              .whereType<Map<String, dynamic>>()
              .map(PendingReview.fromJson)
              .toList()
        : const [];
  }

  Future<MyReview> createReview({
    required String loanId,
    required int rating,
    required String comment,
    required String token,
  }) async {
    final body = await _write('POST', _uri('loans/$loanId/review/'), token, {
      'rating': rating,
      'comment': comment,
    });
    return MyReview.fromJson(body as Map<String, dynamic>);
  }

  Future<MyReview> updateReview(
    String id, {
    required int rating,
    required String comment,
    required String token,
  }) async {
    final body = await _write('PATCH', _uri('reviews/$id/'), token, {
      'rating': rating,
      'comment': comment,
    });
    return MyReview.fromJson(body as Map<String, dynamic>);
  }

  Future<void> deleteReview(String id, {required String token}) =>
      _write('DELETE', _uri('reviews/$id/'), token);

  // ---------- Laporan ----------

  Future<Paginated<Report>> fetchReports({
    String? status,
    int page = 1,
    required String token,
  }) async {
    final query = {
      'page': '$page',
      if (status != null && status.isNotEmpty) 'status': status,
    };
    final body = await _get(_uri('reports/', query), token);
    return Paginated.fromJson(body as Map<String, dynamic>, Report.fromJson);
  }

  Future<ReportChoices> fetchReportChoices({required String token}) async {
    final body = await _get(_uri('reports/choices/'), token);
    return ReportChoices.fromJson(body as Map<String, dynamic>);
  }

  Future<Report> createReport({
    required ReportTargetType targetType,
    required String targetId,
    required String reason,
    required String description,
    required String token,
  }) async {
    final body = await _write('POST', _uri('reports/'), token, {
      'target_type': targetType.value,
      'target_id': targetId.trim(),
      'reason': reason,
      'description': description.trim(),
    });
    return Report.fromJson(body as Map<String, dynamic>);
  }

  Future<Report> updateReport(
    String id, {
    required String reason,
    required String description,
    required String token,
  }) async {
    final body = await _write('PATCH', _uri('reports/$id/'), token, {
      'reason': reason,
      'description': description.trim(),
    });
    return Report.fromJson(body as Map<String, dynamic>);
  }

  Future<void> deleteReport(String id, {required String token}) =>
      _write('DELETE', _uri('reports/$id/'), token);

  // ---------- Helper ----------

  Future<Object?> _get(Uri uri, String token) =>
      _send(() => _client.get(uri, headers: _headers(token)));

  Future<Object?> _write(
    String method,
    Uri uri,
    String token, [
    Map<String, Object?>? payload,
  ]) {
    final headers = _headers(token, json: payload != null);
    final body = payload == null ? null : jsonEncode(payload);
    return _send(
      () => switch (method) {
        'POST' => _client.post(uri, headers: headers, body: body),
        'PATCH' => _client.patch(uri, headers: headers, body: body),
        _ => _client.delete(uri, headers: headers),
      },
    );
  }

  /// Mengirim request, memeriksa status, lalu mengurai JSON (null untuk 204).
  Future<Object?> _send(Future<http.Response> Function() request) async {
    final http.Response response;
    try {
      response = await request().timeout(_timeout);
    } on TimeoutException {
      throw const ReviewApiException(
        408,
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on http.ClientException {
      throw const ReviewApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ReviewApiException(response.statusCode, _errorMessage(response));
    }
    if (response.bodyBytes.isEmpty) return null;
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const ReviewApiException(500, 'Respons server tidak dapat dibaca.');
    }
  }

  String _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) {
        for (final value in body.values) {
          if (value is String && value.isNotEmpty) return value;
          if (value is List && value.isNotEmpty) return value.first.toString();
        }
      }
    } on FormatException {
      // Body bukan JSON (mis. halaman error HTML); pakai pesan umum di bawah.
    }
    return switch (response.statusCode) {
      400 => 'Data yang dikirim tidak valid.',
      401 => 'Sesi berakhir. Silakan masuk kembali.',
      403 => 'Kamu tidak punya izin untuk aksi ini.',
      404 => 'Data tidak ditemukan.',
      >= 500 => 'Terjadi gangguan pada server. Coba lagi nanti.',
      _ => 'Permintaan gagal (kode ${response.statusCode}).',
    };
  }
}
