import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';
import 'loan_request.dart';

enum LoanRole {
  borrower,
  lender,
}

class LoanPage {
  const LoanPage({
    required this.count,
    required this.next,
    required this.previous,
    required this.results,
  });

  final int count;
  final String? next;
  final String? previous;
  final List<LoanRequest> results;

  factory LoanPage.fromJson(Map<String, dynamic> json) {
    final rows = json['results'] as List<dynamic>;

    return LoanPage(
      count: json['count'] as int, 
      next: json['next'] as String?, 
      previous: json['previous'] as String?, 
      results: rows
        .map((row) => LoanRequest.fromJson(row as Map<String, dynamic>))
        .toList(),
      );
  }
}

class LoanApiException implements Exception {
  const LoanApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class LoanService {
  LoanService({required http.Client client}) : _client = client;

  final http.Client _client;

  static final String _baseUrl = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
  static final Uri _loansUri = Uri.parse('$_baseUrl/api/loans/');

  Future<LoanPage> fetchLoans({required LoanRole role, String? status, int page = 1,}) {
    final uri = _loansUri.replace(
      queryParameters: {
        'role': role.name,
        'page': page.toString(),
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );

    return _get(uri, LoanPage.fromJson);
  }

  Future<LoanRequest> fetchLoanDetail(String loanId) {
    final uri = _loansUri.resolve('${Uri.encodeComponent(loanId)}/');

    return _get(uri, LoanRequest.fromJson);
  }

  Future<T> _get<T> (Uri uri, T Function(Map<String, dynamic>) fromJson) async {
    final http.Response response;
    try {
      response = await _client.get(
        uri, 
        headers: {'Accept': 'application/json'}, 
      ).timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const LoanApiException('Server terlalu lama merespons');
    } on http.ClientException {
      throw const LoanApiException('Tidak dapat terhubung ke server');
    }

    if (response.statusCode != 200) {
      throw LoanApiException(_errorMessage(response), statusCode: response.statusCode);
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      return fromJson(body as Map<String, dynamic>);
    } on FormatException {
      throw const LoanApiException('Format data transaksi tidak valid.');
    } on TypeError {
      throw const LoanApiException('Struktur data transaksi tidak sesuai.');
    }
  }

  String _errorMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));

      if (body is Map<String, dynamic>) {
        final detail = body['detail'];
        if (detail is String) return detail;

        // Django mengirim kesalahan filter sebagai {"status": ["..."]} atau {"role": ["..."]}.
        for (final field in ['status', 'role']) {
          final errors = body[field];
          if (errors is List && errors.isNotEmpty) {
            return errors.first.toString();
          }
        }
      }
    } on FormatException {
      // Gunakan pesan berdasarkan kode HTTP jika respons bukan JSON.
    }

    return switch (response.statusCode) {
      403 => 'Akses ditolak. Periksa sesi login dan izin akun.',
      404 => 'Data transaksi atau halaman tidak ditemukan.',
      _ => 'Gagal mengambil transaksi (HTTP ${response.statusCode}).',
    };
  }
}