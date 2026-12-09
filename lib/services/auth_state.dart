import 'package:flutter/foundation.dart';

import '../models/user_profile.dart';
import 'auth_api_client.dart';

/// Menyimpan token autentikasi sesi dan cache profil pengguna saat ini (ChangeNotifier).
class AuthState extends ChangeNotifier {
  AuthState(this._apiClient, {String? initialToken, String? initialUsername})
    : _token = initialToken,
      _username = initialUsername;

  final AuthApiClient _apiClient;
  String? _token;
  String? _username;
  UserProfile? _cachedProfile;
  bool _isLoadingProfile = false;
  String? _profileError;

  String? get token => _token;
  String? get username => _username;
  bool get isLoggedIn => _token != null;
  UserProfile? get cachedProfile => _cachedProfile;
  bool get isLoadingProfile => _isLoadingProfile;
  String? get profileError => _profileError;

  Future<void> login(String username, String password) async {
    final obtainedToken = await _apiClient.obtainToken(username, password);
    _token = obtainedToken;
    _username = username.trim();
    _cachedProfile = null;
    _profileError = null;
    notifyListeners();
  }

  Future<void> loginWithGoogle(String idToken) async {
    final result = await _apiClient.loginWithGoogle(idToken);
    _token = result.token;
    _username = result.username.isNotEmpty ? result.username : null;
    _cachedProfile = null;
    _profileError = null;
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
    _cachedProfile = null;
    _profileError = null;
    notifyListeners();
  }

  /// Memuat profil milik pengguna saat ini, dengan dukungan cache di memori.
  Future<UserProfile?> loadMyProfile({bool forceRefresh = false}) async {
    final currentToken = _token;
    if (currentToken == null) {
      return null;
    }
    if (!forceRefresh && _cachedProfile != null) {
      return _cachedProfile;
    }
    if (_isLoadingProfile) {
      return _cachedProfile;
    }

    _isLoadingProfile = true;
    _profileError = null;
    notifyListeners();

    try {
      final profile = await _apiClient.fetchMyProfile(token: currentToken);
      if (_token == currentToken) {
        _cachedProfile = profile;
        _username = profile.username;
      }
      return profile;
    } on AuthApiException catch (e) {
      if (_token == currentToken) {
        _profileError = e.message;
      }
      return null;
    } finally {
      _isLoadingProfile = false;
      notifyListeners();
    }
  }

  /// Memperbarui cache profil secara instan setelah edit profil berhasil.
  void updateCachedProfile(UserProfile profile) {
    _cachedProfile = profile;
    _username = profile.username;
    _profileError = null;
    notifyListeners();
  }

  /// Menonaktifkan akun pengguna saat ini lalu membersihkan sesi lokal.
  Future<String> deactivateAccount() async {
    final current = _token;
    if (current == null) {
      throw const AuthApiException(
        401,
        'Sesi tidak valid. Silakan masuk kembali.',
      );
    }

    final detail = await _apiClient.deactivateAccount(token: current);
    _token = null;
    _username = null;
    _cachedProfile = null;
    _isLoadingProfile = false;
    _profileError = null;
    notifyListeners();
    return detail;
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
      _cachedProfile = null;
      _isLoadingProfile = false;
      _profileError = null;
      notifyListeners();
    }
  }
}
