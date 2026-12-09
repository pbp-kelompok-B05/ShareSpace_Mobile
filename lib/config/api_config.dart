import 'package:flutter/foundation.dart';

/// Konfigurasi API terpusat. Jangan menulis base URL di tempat lain.
class ApiConfig {
  const ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Base URL backend Django.
  /// - Android Emulator: `http://10.0.2.2:8000`
  /// - Web (Chrome) / Desktop / iOS Simulator: `http://localhost:8000`
  /// Ganti saat build, mis. URL PWS:
  /// `flutter run --dart-define=API_BASE_URL=https://<host-pws>/<path>`
  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Batas waktu tiap request ke web service.
  static const Duration timeout = Duration(seconds: 15);

  /// Web Client ID Google OAuth (sama dengan `GOOGLE_CLIENT_ID` di backend PWS).
  /// Isi saat build: `--dart-define=GOOGLE_CLIENT_ID=<web-client-id>`
  static const String googleClientId = String.fromEnvironment(
    'GOOGLE_CLIENT_ID',
  );

  /// Endpoint Modul 1 (app `authentication` di Django).
  static const String authTokenPath = '/api/v1/auth/token/';
  static const String authRegisterPath = '/api/v1/auth/register/';
  static const String authGooglePath = '/api/v1/auth/google/';
  static const String authLogoutPath = '/api/v1/auth/logout/';
  static const String authDeactivatePath = '/api/v1/auth/deactivate/';
  static const String authProfilesPath = '/api/v1/auth/profiles/';
  static const String authProfileMePath = '/api/v1/auth/profiles/me/';
  static const String authHelpRequestsPath = '/api/v1/auth/help-requests/';

  /// Endpoint Modul 2 (app `items` di Django).
  static const String itemsPath = '/api/v1/items/';

  /// Endpoint Modul 4 (app `cod_location` di Django).
  static const String codLocationsPath = '/api/cod/locations/';
  static const String codPlacesPath = '/api/cod/places/';
  static const String codLoansPath = '/api/cod/loans/';
  static const String codSchedulesPath = '/api/cod/schedules/';

  static String codLocationDetailPath(String locationId) =>
      '$codLocationsPath$locationId/';

  static String codLoanSchedulesPath(String loanId) =>
      '$codLoansPath$loanId/schedules/';

  static String codScheduleDetailPath(String scheduleId) =>
      '$codSchedulesPath$scheduleId/';

  /// Prefiks endpoint Modul 5 (app `review` di Django).
  static const String reviewPath = '/api/review/';
}
