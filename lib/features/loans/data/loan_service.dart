
import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../config/api_config.dart';
import 'loan_request.dart';
import 'loan_csrf.dart' if (dart.library.js_interop) 'loan_csrf_web.dart';
import 'loan_schedule.dart';
import '../../review/data/review_service.dart';

enum LoanRole {
  borrower,
  lender,
}

enum LoanAction {
  cancel(
    'cancel',
    'Batalkan pengajuan',
    'Pengajuan ini akan dibatalkan.',
    'Pengajuan berhasil dibatalkan.',
  ),
  approve(
    'approve',
    'Setujui pengajuan',
    'Pengajuan lain yang masih menunggu untuk barang ini akan ditolak.',
    'Pengajuan berhasil disetujui.',
  ),
  reject(
    'reject',
    'Tolak pengajuan',
    'Pengajuan peminjaman ini akan ditolak.',
    'Pengajuan berhasil ditolak.',
  ),
  markBorrowed(
    'mark_borrowed',
    'Tandai sudah diserahkan',
    'Pastikan barang sudah diterima oleh peminjam.',
    'Penyerahan barang berhasil dicatat.',
  ),
  requestReturn(
    'request_return',
    'Ajukan pengembalian',
    'Pemilik akan diminta mengonfirmasi setelah menerima barang kembali.',
    'Pengembalian berhasil diajukan.',
  ),
  complete(
    'complete',
    'Konfirmasi pengembalian',
    'Pastikan barang sudah kamu terima kembali sebelum menyelesaikan transaksi.',
    'Transaksi peminjaman selesai.'
  );

  const LoanAction(
    this.apiName,
    this.buttonText,
    this.confirmationText,
    this.successText,
  );

  final String apiName;
  final String buttonText;
  final String confirmationText;
  final String successText;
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
  LoanService({
    required this._client,
    this.token,
    this.onUnauthorized,
  });

  final http.Client _client;
  final String? token;
  final void Function()? onUnauthorized;
  late final ReviewService reviewService = ReviewService(client: _client);

  static final String _baseUrl = ApiConfig.baseUrl.replaceFirst(RegExp(r'/+$'), '');
  static final Uri _loansUri = Uri.parse('$_baseUrl/api/loans/');

  Map<String, String> _headers() {
    final headers = {
      'Accept': 'application/json',
    };

    final currentToken = token;
    if (currentToken != null && currentToken.isNotEmpty) {
      headers['Authorization'] = 'Token $currentToken';
    }

    return headers;
  }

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

  // Mengambil jadwal COD berdasarkan ID transaksi.
  Future<List<LoanSchedule>> fetchLoanSchedules(String loanId) {
    final id = Uri.encodeComponent(loanId);
    final uri = Uri.parse('$_baseUrl/api/cod/loans/$id/schedules/');

    return _getJson(uri, (body) {
      final List<dynamic> rows;

      if (body is List) {
        rows = body;
      } else {
        final data = body as Map<String, dynamic>;
        rows = data['results'] as List<dynamic>;
      }

      final schedules = <LoanSchedule>[];

      for (final row in rows) {
        schedules.add(
          LoanSchedule.fromJson(row as Map<String, dynamic>),
        );
      }

      return schedules;
    });
  }

  // Mengambil informasi lokasi COD.
  Future<String> fetchCodLocation(String locationId) {
    final id = Uri.encodeComponent(locationId);

    final uri = Uri.parse('$_baseUrl/api/cod/locations/$id/');

    return _get(uri, (data) {
      final name = data['name'] as String;
      final address = data['address'] as String;

      return '$name\n$address';
    });
  }

  // Mengambil respons berbentuk objek JSON.
  Future<T> _get<T>(Uri uri, T Function(Map<String, dynamic>) fromJson) {
    return _getJson(uri, (body) {
      return fromJson(body as Map<String, dynamic>);
    });
  }

  // Mengambil respons JSON berupa objek atau daftar.
  Future<T> _getJson<T>(Uri uri, T Function(Object?) fromJson) async {
    final http.Response response;

    try {
      response = await _client.get(
        uri,
        headers: _headers(),
      ).timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const LoanApiException(
        'Server terlalu lama merespons.',
      );
    } on http.ClientException {
      throw const LoanApiException(
        'Tidak dapat terhubung ke server.',
      );
    }

    if (response.statusCode != 200) {
      throw LoanApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));

      return fromJson(body);
    } on FormatException {
      throw const LoanApiException(
        'Format data tidak valid.',
      );
    } on TypeError {
      throw const LoanApiException(
        'Struktur data tidak sesuai.',
      );
    }
  }

  String _errorMessage(http.Response response) {
    if (response.statusCode == 401) { // Token tidak valid atau sudah tidak berlaku
      onUnauthorized?.call();
      return 'Sesi tidak valid, silakan masuk kembali';
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));

      if (body is Map<String, dynamic>) {
        final detail = body['detail'];
        if (detail is String) return detail;

        // Django mengirim kesalahan filter sebagai {"status": ["..."]} atau {"role": ["..."]}.
        for (final field in ['item', 'start_date', 'due_date', 'notes', 'status', 'role', 'g-recaptcha-response', 'non_field_errors']) {
          final errors = body[field];
          if (errors is List && errors.isNotEmpty) {
            return errors.first.toString();
          }
          if (errors is String && errors.isNotEmpty) {
            return errors;
          }
        }
      }
    } on FormatException {
      // Gunakan pesan berdasarkan kode HTTP jika respons bukan JSON.
    }

    return switch (response.statusCode) {
      400 => 'Data pengajuan tidak valid.',
      403 => 'Akses ditolak. Periksa sesi login dan izin akun.',
      404 => 'Data transaksi atau halaman tidak ditemukan.',
      409 => 'Status transaksi atau ketersediaan barang telah berubah.',
      503 => 'Layanan sedang tidak tersedia.',
      _ => 'Gagal mengambil transaksi (HTTP ${response.statusCode}).',
    };
  }

  // Header untuk request yang mengubah data
  Map<String, String> _writeHeaders(Uri uri) {
    final header = _headers();
    header['Content-Type'] = 'application/json';
    final csrfToken = readLoanCsrfToken(uri);
    
    if (csrfToken != null && csrfToken.isNotEmpty) {
      header['X-CSRFToken'] = csrfToken;
    }

    return header;
  }

  // Ubah format DateTime
  String _formatApiDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');

    return '$year-$month-$day';
  }

  // Membuat pengajuan peminjaman.
  Future<LoanRequest> createLoan({
    required int itemId,
    required DateTime startDate,
    required DateTime dueDate,
    required String notes,
    required String recaptchaToken,
  }) async {
    // Pastikan pengguna sudah menyelesaikan reCAPTCHA.
    if (recaptchaToken.trim().isEmpty) {
      throw const LoanApiException(
        'Selesaikan verifikasi reCAPTCHA terlebih dahulu.',
      );
    }

    // Siapkan data yang akan dikirim ke Django.
    final body = {
      'item': itemId,
      'start_date': _formatApiDate(startDate),
      'due_date': _formatApiDate(dueDate),
      'notes': notes.trim(),
      'g-recaptcha-response': recaptchaToken.trim(),
    };

    // Kirim pengajuan menggunakan metode POST.
    final response = await _checkChange(
      _client.post(
        _loansUri,
        headers: _writeHeaders(_loansUri),
        body: jsonEncode(body),
      ),
      expectedStatus: 201,
    );

    // Ubah respons Django menjadi objek LoanRequest.
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));

      return LoanRequest.fromJson(
        data as Map<String, dynamic>,
      );
    } on FormatException {
      throw const LoanApiException(
        'Pengajuan berhasil dibuat, tetapi respons tidak dapat dibaca. '
        'Periksa daftar transaksi.',
        statusCode: 201,
      );
    } on TypeError {
      throw const LoanApiException(
        'Pengajuan berhasil dibuat, tetapi struktur data tidak sesuai. '
        'Periksa daftar transaksi.',
        statusCode: 201,
      );
    }
  }

  // Edit tanggal dan catatan satu pengajuan
  Future updateLoan({
    required String loanId,
    required DateTime startDate,
    required DateTime dueDate,
    required String notes,
  }) async {
    final uri = _loansUri.resolve('${Uri.encodeComponent(loanId)}/');
    final body = {
      'start_date': _formatApiDate(startDate),
      'due_date': _formatApiDate(dueDate),
      'notes': notes.trim(),
    };

    await _checkChange(_client.patch(
      uri,
      headers: _writeHeaders(uri),
      body: jsonEncode(body),
    ));
  }

  // Periksa hasil request (200 berhasil)
  Future _checkChange(Future request, {int expectedStatus = 200}) async {
    final http.Response response;

    try {
      response = await request.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const LoanApiException('Server belum memberi konfirmasi. Periksa kembali transaksi.');
    } on http.ClientException {
      throw const LoanApiException('Server belum memberi konfirmasi. Periksa kembali transaksi.');
    }

    if (response.statusCode != expectedStatus) {
      throw LoanApiException(
        _errorMessage(response),
        statusCode: response.statusCode,
      );
    }

    return response;
  }

  // Kirim satu tindakan perubahan status ke Django
  Future performAction(String loanId, LoanAction action) async {
    final actionPath = action.apiName.replaceAll('_', '-');
    final uri = _loansUri.resolve(
      '${Uri.encodeComponent(loanId)}/$actionPath/',
    );
    await _checkChange(
      _client.post(uri, headers: _writeHeaders(uri)),
    );
  }

  Future cancelLoan(String loanId) async {
    return performAction(loanId, LoanAction.cancel);
  }
}
