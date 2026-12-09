import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/user_profile.dart';

/// Exception saat permintaan autentikasi ke API DRF gagal (status non-2xx).
class AuthApiException implements Exception {
  const AuthApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'AuthApiException($statusCode): $message';
}

/// HTTP client untuk endpoint autentikasi token DRF (Modul 1).
class AuthApiClient {
  AuthApiClient({http.Client? client, String? baseUrl, Duration? timeout})
    : _client = client ?? http.Client(),
      baseUrl = baseUrl ?? ApiConfig.baseUrl,
      _timeout = timeout ?? ApiConfig.timeout;

  final http.Client _client;
  final String baseUrl;
  final Duration _timeout;

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  Future<String> obtainToken(String username, String password) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authTokenPath),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'username': username.trim(), 'password': password}),
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final token = decoded['token'];
    if (token is! String || token.isEmpty) {
      throw const AuthApiException(500, 'Token autentikasi tidak ditemukan.');
    }
    return token;
  }

  Future<String> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
    String fullName = '',
  }) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authRegisterPath),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'username': username.trim(),
          'email': email.trim(),
          'full_name': fullName.trim(),
          'password': password,
          'password_confirm': passwordConfirm,
        }),
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final token = decoded['token'];
    if (token is! String || token.isEmpty) {
      throw const AuthApiException(500, 'Token autentikasi tidak ditemukan.');
    }
    return token;
  }

  Future<({String token, String username})> loginWithGoogle(
    String credential,
  ) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authGooglePath),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({'credential': credential.trim()}),
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final token = decoded['token'];
    final username = decoded['username'];
    if (token is! String || token.isEmpty) {
      throw const AuthApiException(500, 'Token autentikasi tidak ditemukan.');
    }
    return (token: token, username: username is String ? username : '');
  }

  Future<void> logout({required String token}) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authLogoutPath),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        },
      ),
    );
    _ensureSuccess(response);
  }

  Future<String> deactivateAccount({required String token}) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authDeactivatePath),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        },
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final detail = decoded['detail'];
    if (detail is String && detail.isNotEmpty) {
      return detail;
    }
    return 'Akun Anda telah berhasil dinonaktifkan.';
  }

  Future<UserProfile> fetchMyProfile({required String token}) async {
    final response = await _send(
      () => _client.get(
        _uri(ApiConfig.authProfileMePath),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        },
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return UserProfile.fromJson(decoded);
  }

  Future<UserProfile> updateMyProfile({
    required String token,
    required String fullName,
    required String npm,
    required String phoneNumber,
    required String address,
    required String profilePictureUrl,
    bool includeNpm = true,
  }) async {
    final payload = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone_number': phoneNumber.trim(),
      'address': address.trim(),
      'profile_picture_url': profilePictureUrl.trim(),
    };
    if (includeNpm) {
      payload['npm'] = npm.trim();
    }

    final response = await _send(
      () => _client.patch(
        _uri(ApiConfig.authProfileMePath),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=UTF-8',
          'Authorization': 'Token $token',
        },
        body: jsonEncode(payload),
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return UserProfile.fromJson(decoded);
  }

  Future<List<PublicUserProfile>> fetchPublicProfiles({
    required String token,
    required String query,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return const [];
    }
    final uri = _uri(ApiConfig.authProfilesPath)
        .replace(queryParameters: <String, String>{'q': trimmed});
    final response = await _send(
      () => _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        },
      ),
    );
    _ensureSuccess(response);
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) {
      return const [];
    }
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(PublicUserProfile.fromJson)
        .toList();
  }

  Future<PublicUserProfile> fetchPublicProfileDetail(
    String username, {
    required String token,
  }) async {
    final encoded = Uri.encodeComponent(username.trim());
    final response = await _send(
      () => _client.get(
        _uri('${ApiConfig.authProfilesPath}$encoded/'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Token $token',
        },
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return PublicUserProfile.fromJson(decoded);
  }

  /// Mengirim permohonan bantuan login tanpa token (izin backend: IsUnauthenticatedOnly).
  Future<String> submitHelpRequest({
    required String emailOrUsername,
    required String contactEmail,
    required String issueType,
    required String message,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri(ApiConfig.authHelpRequestsPath),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json; charset=UTF-8',
        },
        body: jsonEncode({
          'email_or_username': emailOrUsername.trim(),
          'contact_email': contactEmail.trim(),
          'issue_type': issueType,
          'message': message.trim(),
        }),
      ),
    );
    _ensureSuccess(response);
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final detail = decoded['detail'];
    if (detail is String && detail.isNotEmpty) {
      return detail;
    }
    return 'Permohonan bantuan Anda telah diterima.';
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw const AuthApiException(
        408,
        'Server terlalu lama merespons. Coba lagi.',
      );
    } on http.ClientException {
      throw const AuthApiException(
        0,
        'Tidak dapat terhubung ke server. Periksa koneksi internet.',
      );
    }
  }

  void _ensureSuccess(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }
    throw AuthApiException(response.statusCode, _extractErrorMessage(response));
  }

  String _extractErrorMessage(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map<String, dynamic>) {
        if (body['detail'] is String) {
          return body['detail'] as String;
        }
        if (body['non_field_errors'] is List &&
            (body['non_field_errors'] as List).isNotEmpty) {
          return (body['non_field_errors'] as List).first.toString();
        }
        for (final entry in body.entries) {
          final value = entry.value;
          if (value is List && value.isNotEmpty) {
            return value.first.toString();
          }
          if (value is String && value.isNotEmpty) {
            return value;
          }
        }
      }
    } on FormatException {
      // Abaikan body non-JSON dan gunakan pesan umum berdasarkan status HTTP.
    }
    if (response.statusCode == 400) {
      return 'Data yang dimasukkan tidak valid.';
    } else if (response.statusCode == 401) {
      return 'Sesi tidak valid. Silakan masuk kembali.';
    } else if (response.statusCode == 429) {
      return 'Terlalu banyak percobaan. Coba lagi sebentar lagi.';
    } else if (response.statusCode >= 500) {
      return 'Terjadi gangguan pada server. Coba lagi nanti.';
    }
    return 'Permintaan gagal (kode ${response.statusCode}).';
  }
}
