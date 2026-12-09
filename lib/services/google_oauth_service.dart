import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/api_config.dart';
import 'auth_api_client.dart';

/// Pembungkus Google Sign-In (`google_sign_in` v7) untuk mengambil Google ID Token
/// yang kemudian ditukar ke DRF Token melalui `POST /api/v1/auth/google/`.
class GoogleOAuthService {
  GoogleOAuthService._();

  static bool _initialized = false;

  /// Membuka alur masuk Google dan mengembalikan ID Token (atau `null` bila dibatalkan).
  static Future<String?> requestIdToken() async {
    final clientId = ApiConfig.googleClientId.trim();
    if (clientId.isEmpty) {
      throw const AuthApiException(
        0,
        'GOOGLE_CLIENT_ID belum dikonfigurasi saat build aplikasi.',
      );
    }

    final signIn = GoogleSignIn.instance;
    if (!_initialized) {
      await signIn.initialize(
        clientId: kIsWeb ? clientId : null,
        serverClientId: kIsWeb ? null : clientId,
      );
      _initialized = true;
    }

    if (!signIn.supportsAuthenticate()) {
      throw const AuthApiException(
        0,
        'Masuk dengan Google hanya didukung pada perangkat Android / iOS.',
      );
    }

    try {
      final account = await signIn.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw const AuthApiException(
          0,
          'ID token Google tidak diterima. Pastikan Android Client ID dan SHA-1 sudah terdaftar di Google Cloud Console.',
        );
      }
      return idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw AuthApiException(0, 'Autentikasi Google gagal (${e.code.name}).');
    }
  }
}
