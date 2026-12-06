import 'package:flutter/foundation.dart';

import 'auth_api_client.dart';

/// Menyimpan token autentikasi sesi saat ini di memori (ChangeNotifier).
class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken, String? initialUsername})
    : _token = initialToken,
      _username = initialUsername;

  final AuthApiClient _apiClient;
  String? _token;
  String? _username;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    final obtainedToken = await _apiClient.obtainToken(username, password);
    _token = obtainedToken;
    _username = username.trim();
    notifyListeners();
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
    required String passwordConfirm,
    String fullName = '',
  }) async {
    final obtainedToken = await _apiClient.register(
      username: username,
      email: email,
      password: password,
      passwordConfirm: passwordConfirm,
      fullName: fullName,
    );
    _token = obtainedToken;
    _username = username.trim();
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;

    try {
      await _apiClient.logout(token: current);
    } on AuthApiException {
      // Tetap bersihkan sesi lokal meskipun token di server sudah kedaluwarsa.
    } finally {
      _token = null;
      _username = null;
      notifyListeners();
    }
  }
}
