import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/screens/auth_profile_page.dart';
import 'package:sharespace_mobile/screens/login_screen.dart';
import 'package:sharespace_mobile/services/auth_api_client.dart';
import 'package:sharespace_mobile/services/auth_state.dart';
import 'package:sharespace_mobile/theme/app_theme.dart';

Map<String, dynamic> _sampleProfileJson({
  String fullName = 'Pengguna ShareSpace',
  String npm = '2500000000',
  String phone = '081200000000',
  String address = 'Depok, Jawa Barat',
  String photoUrl = '',
  bool isVerified = true,
  int? trustScore = 92,
  double? averageRating = 4.9,
}) {
  return {
    'id': 1,
    'username': 'nama.pengguna',
    'email': 'pengguna@example.com',
    'full_name': fullName,
    'npm': npm,
    'phone_number': phone,
    'address': address,
    'profile_picture_url': photoUrl,
    'auth_provider': 'local',
    'auth_provider_display': 'Lokal',
    'is_verified': isVerified,
    'reputation': {
      'trust_score': trustScore,
      'trust_level': trustScore == null ? 'Pengguna baru' : 'Sangat terpercaya',
      'trust_description': trustScore == null
          ? 'Belum cukup riwayat transaksi untuk menghitung Trust Score.'
          : 'Rekam jejak peminjaman sangat baik.',
      'average_rating': averageRating,
      'reviews_count': trustScore == null ? 0 : 12,
      'completed_loans_count': trustScore == null ? 0 : 18,
      'borrowed_loans_count': trustScore == null ? 0 : 5,
      'owned_items_count': trustScore == null ? 0 : 3,
    },
  };
}

void main() {
  testWidgets(
    'AuthProfilePage menampilkan pengguna baru (trust_score null -> -, Belum diatur, tanpa NPM/badge)',
    (WidgetTester tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/profiles/me/') {
          return http.Response(
            jsonEncode(
              _sampleProfileJson(
                fullName: '',
                npm: '',
                phone: '',
                address: '',
                isVerified: false,
                trustScore: null,
                averageRating: null,
              ),
            ),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(
        apiClient,
        initialToken: 'token-baru',
        initialUsername: 'nama.pengguna',
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthApiClient>.value(value: apiClient),
            ChangeNotifierProvider<AuthState>.value(value: authState),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const AuthProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('0 / 100'), findsNothing);
      expect(find.text('-'), findsOneWidget);
      expect(find.text('Pengguna baru'), findsOneWidget);
      expect(find.text('Belum diatur'), findsNWidgets(2));
      expect(find.text('NPM'), findsNothing);
      expect(find.text('Terverifikasi'), findsNothing);
      expect(find.text('Bantuan Login & Kendala Akun'), findsNothing);
    },
  );

  testWidgets(
    'AuthProfilePage memuat profil dari API, ubah profil (PATCH), dan cari pengguna (search-only)',
    (WidgetTester tester) async {
      var currentProfile = _sampleProfileJson();
      final queriedKeywords = <String>[];

      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/profiles/me/' &&
            request.method == 'GET') {
          expect(request.headers['Authorization'], 'Token token-aktif');
          return http.Response(jsonEncode(currentProfile), 200);
        }
        if (request.url.path == '/api/v1/auth/profiles/me/' &&
            request.method == 'PATCH') {
          expect(request.headers['Authorization'], 'Token token-aktif');
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          currentProfile = _sampleProfileJson(
            fullName: body['full_name'] as String? ?? '',
            npm: body['npm'] as String? ?? '',
            phone: body['phone_number'] as String? ?? '',
            address: body['address'] as String? ?? '',
            photoUrl: body['profile_picture_url'] as String? ?? '',
          );
          return http.Response(jsonEncode(currentProfile), 200);
        }
        if (request.url.path == '/api/v1/auth/profiles/' &&
            request.method == 'GET') {
          expect(request.headers['Authorization'], 'Token token-aktif');
          final q = request.url.queryParameters['q'] ?? '';
          queriedKeywords.add(q);
          if (q == 'tidakada') {
            return http.Response(jsonEncode([]), 200);
          }
          return http.Response(
            jsonEncode([
              {
                'id': 2,
                'username': 'rekan.komunitas',
                'full_name': 'Rekan Komunitas',
                'profile_picture_url': '',
                'auth_provider': 'local',
                'auth_provider_display': 'Lokal',
                'is_verified': true,
              },
            ]),
            200,
          );
        }
        if (request.url.path == '/api/v1/auth/profiles/rekan.komunitas/' &&
            request.method == 'GET') {
          expect(request.headers['Authorization'], 'Token token-aktif');
          return http.Response(
            jsonEncode({
              'id': 2,
              'username': 'rekan.komunitas',
              'full_name': 'Rekan Komunitas',
              'profile_picture_url': '',
              'auth_provider': 'local',
              'auth_provider_display': 'Lokal',
              'is_verified': true,
              'reputation': {
                'trust_score': 85,
                'trust_level': 'Terpercaya',
                'trust_description': 'Aktif di komunitas.',
                'average_rating': 4.8,
                'reviews_count': 6,
                'completed_loans_count': 9,
                'borrowed_loans_count': 2,
                'owned_items_count': 4,
              },
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(
        apiClient,
        initialToken: 'token-aktif',
        initialUsername: 'nama.pengguna',
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthApiClient>.value(value: apiClient),
            ChangeNotifierProvider<AuthState>.value(value: authState),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const AuthProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profil saya'), findsNWidgets(2));
      expect(find.text('Pengguna ShareSpace'), findsOneWidget);
      expect(find.text('92 / 100'), findsOneWidget);
      expect(find.text('Terverifikasi'), findsOneWidget);
      expect(find.text('3 Barang'), findsOneWidget);
      expect(find.text('5 Kali'), findsOneWidget);

      // Uji navigasi ke form Ubah Profil, validasi, lalu PATCH ke API.
      await tester.ensureVisible(find.text('Ubah profil'));
      await tester.tap(find.text('Ubah profil'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor Pokok Mahasiswa (NPM)'),
        'abc123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Foto Profil (Opsional)'),
        'ftp://invalid-url',
      );
      await tester.ensureVisible(find.text('Simpan perubahan'));
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('NPM hanya boleh memuat angka.'), findsOneWidget);
      expect(
        find.text(
          'URL foto profil harus diawali dengan http:// atau https://.',
        ),
        findsOneWidget,
      );

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Pengguna Diperbarui',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor Pokok Mahasiswa (NPM)'),
        '2500001234',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Foto Profil (Opsional)'),
        '',
      );
      await tester.ensureVisible(find.text('Simpan perubahan'));
      await tester.tap(find.text('Simpan perubahan'));
      await tester.pumpAndSettle();

      expect(find.text('Pengguna Diperbarui'), findsOneWidget);
      expect(find.text('2500001234'), findsOneWidget);

      // Tunggu SnackBar konfirmasi selesai agar tidak menutupi tombol di bawah.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Uji navigasi ke Pencarian Pengguna (search-only, debounced search, & detail).
      await tester.ensureVisible(find.text('Cari Pengguna ShareSpace'));
      await tester.tap(find.text('Cari Pengguna ShareSpace'));
      await tester.pumpAndSettle();

      expect(queriedKeywords, isEmpty);
      expect(find.text('Rekan Komunitas'), findsNothing);

      await tester.enterText(find.byType(TextField), 'tidakada');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Pengguna tidak ditemukan.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'rekan');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(queriedKeywords, contains('rekan'));
      expect(find.text('Rekan Komunitas'), findsOneWidget);

      await tester.tap(find.text('Rekan Komunitas'));
      await tester.pumpAndSettle();
      expect(find.text('85 / 100'), findsOneWidget);
    },
  );

  testWidgets(
    'LoginScreen membuka form Bantuan Login dan kirim POST tanpa token',
    (WidgetTester tester) async {
      var receivedAuthHeader = false;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/help-requests/' &&
            request.method == 'POST') {
          receivedAuthHeader = request.headers.containsKey('Authorization');
          return http.Response(
            jsonEncode({
              'detail': 'Permohonan bantuan Anda telah diterima. Jika akun terdaftar, admin akan menghubungi email kontakmu.',
            }),
            201,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(apiClient);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthApiClient>.value(value: apiClient),
            ChangeNotifierProvider<AuthState>.value(value: authState),
          ],
          child: MaterialApp(theme: AppTheme.light, home: const LoginScreen()),
        ),
      );

      await tester.ensureVisible(find.text('Butuh bantuan login?'));
      await tester.tap(find.text('Butuh bantuan login?'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username atau Email Akun'),
        'nama.pengguna',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email Kontak Aktif'),
        'pengguna@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Detail Kendala'),
        'Lupa kata sandi akun lokal saat ingin masuk.',
      );

      await tester.ensureVisible(find.text('Kirim Permohonan Bantuan'));
      await tester.tap(find.text('Kirim Permohonan Bantuan'));
      await tester.pumpAndSettle();

      expect(receivedAuthHeader, isFalse);
      expect(find.text('Permohonan Bantuan Diterima'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthProfilePage konfirmasi Nonaktifkan akun memanggil POST /deactivate/ dan logout',
    (WidgetTester tester) async {
      var deactivatedCalled = false;
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/profiles/me/') {
          return http.Response(jsonEncode(_sampleProfileJson()), 200);
        }
        if (request.url.path == '/api/v1/auth/deactivate/' &&
            request.method == 'POST') {
          expect(request.headers['Authorization'], 'Token token-aktif');
          deactivatedCalled = true;
          return http.Response(
            jsonEncode({'detail': 'Akun Anda telah berhasil dinonaktifkan.'}),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(
        apiClient,
        initialToken: 'token-aktif',
        initialUsername: 'nama.pengguna',
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthApiClient>.value(value: apiClient),
            ChangeNotifierProvider<AuthState>.value(value: authState),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: const AuthProfilePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Nonaktifkan akun'));
      await tester.tap(find.text('Nonaktifkan akun'));
      await tester.pumpAndSettle();

      expect(find.text('Nonaktifkan akun?'), findsOneWidget);
      await tester.tap(find.text('Ya, Nonaktifkan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(deactivatedCalled, isTrue);
      expect(authState.isLoggedIn, isFalse);
      expect(authState.cachedProfile, isNull);
    },
  );
}
