import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/screens/login_screen.dart';
import 'package:sharespace_mobile/screens/register_screen.dart';
import 'package:sharespace_mobile/services/auth_api_client.dart';
import 'package:sharespace_mobile/services/auth_state.dart';
import 'package:sharespace_mobile/widgets/auth_guard.dart';

void main() {
  group('AuthApiClient & AuthState', () {
    test('login menyimpan token dan logout menghapusnya', () async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/token/') {
          return http.Response(jsonEncode({'token': 'abc123token'}), 200);
        }
        if (request.url.path == '/api/v1/auth/logout/') {
          expect(request.headers['Authorization'], 'Token abc123token');
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(apiClient);

      expect(authState.isLoggedIn, isFalse);
      await authState.login('pengguna', 'Password123!');
      expect(authState.isLoggedIn, isTrue);
      expect(authState.token, 'abc123token');
      expect(authState.username, 'pengguna');

      await authState.logout();
      expect(authState.isLoggedIn, isFalse);
      expect(authState.token, isNull);
    });

    test('logout tetap membersihkan token lokal meski server gagal', () async {
      final mockClient = MockClient((_) async => http.Response('Error', 401));
      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(
        apiClient,
        initialToken: 'stale-token',
        initialUsername: 'pengguna',
      );

      await authState.logout();
      expect(authState.isLoggedIn, isFalse);
      expect(authState.token, isNull);
    });

    test('register mengirim payload dan menyimpan token baru', () async {
      final mockClient = MockClient((request) async {
        expect(request.url.path, '/api/v1/auth/register/');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['username'], 'pengguna_baru');
        expect(body['email'], 'baru@example.com');
        return http.Response(
          jsonEncode({
            'token': 'reg-token-999',
            'username': 'pengguna_baru',
            'email': 'baru@example.com',
          }),
          201,
        );
      });

      final apiClient = AuthApiClient(
        client: mockClient,
        baseUrl: 'http://localhost:8000',
      );
      final authState = AuthState(apiClient);

      await authState.register(
        username: 'pengguna_baru',
        email: 'baru@example.com',
        fullName: 'Pengguna Baru',
        password: 'PasswordKuat123!',
        passwordConfirm: 'PasswordKuat123!',
      );
      expect(authState.isLoggedIn, isTrue);
      expect(authState.token, 'reg-token-999');
    });
  });

  group('LoginScreen, RegisterScreen, dan ensureLoggedIn', () {
    testWidgets('validasi form login dan berhasil masuk', (tester) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/token/') {
          return http.Response(jsonEncode({'token': 'tok-login'}), 200);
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
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();
      expect(find.text('Username tidak boleh kosong.'), findsOneWidget);
      expect(find.text('Password tidak boleh kosong.'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'),
        'pengguna',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'Password123!',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      expect(authState.isLoggedIn, isTrue);
      expect(authState.token, 'tok-login');
    });

    testWidgets('navigasi ke RegisterScreen dan validasi pendaftaran', (
      tester,
    ) async {
      final mockClient = MockClient((request) async {
        if (request.url.path == '/api/v1/auth/register/') {
          return http.Response(jsonEncode({'token': 'tok-reg'}), 201);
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
          child: const MaterialApp(home: LoginScreen()),
        ),
      );

      await tester.tap(find.text('Belum punya akun? Daftar'));
      await tester.pumpAndSettle();
      expect(find.byType(RegisterScreen), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Username'),
        'user_baru',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'user@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'PasswordKuat123!',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi Password'),
        'PasswordKuat123!',
      );
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
      await tester.pumpAndSettle();

      expect(authState.isLoggedIn, isTrue);
      expect(authState.token, 'tok-reg');
    });

    testWidgets('ensureLoggedIn membuka LoginScreen saat belum masuk', (
      tester,
    ) async {
      final mockClient = MockClient((_) async => http.Response('', 200));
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
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: ElevatedButton(
                  onPressed: () => ensureLoggedIn(context),
                  child: const Text('Aksi Terproteksi'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aksi Terproteksi'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
    });
  });
}
