import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharespace_mobile/screens/auth_profile_page.dart';
import 'package:sharespace_mobile/theme/app_theme.dart';

void main() {
  testWidgets(
    'AuthProfilePage renders profile, edit form validation, and help form',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: const AuthProfilePage(),
        ),
      );

      expect(find.text('Profil & Akun'), findsOneWidget);
      expect(find.text('Pengguna ShareSpace'), findsOneWidget);
      expect(find.text('Trust Score & Reputasi'), findsOneWidget);
      expect(find.text('Akun Terverifikasi'), findsOneWidget);

      // Uji navigasi ke form Edit Profil dan validasinya.
      await tester.ensureVisible(find.text('Edit Profil Pengguna'));
      await tester.tap(find.text('Edit Profil Pengguna'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor Pokok Mahasiswa (NPM)'),
        'abc123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Foto Profil (Opsional)'),
        'ftp://invalid-url',
      );
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('NPM hanya boleh memuat angka.'), findsOneWidget);
      expect(
        find.text(
          'URL foto profil harus diawali dengan http:// atau https://.',
        ),
        findsOneWidget,
      );

      // Perbaiki input agar valid lalu pastikan AlertDialog ringkasan muncul.
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama Lengkap'),
        'Pengguna Uji',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nomor Pokok Mahasiswa (NPM)'),
        '2500001234',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Foto Profil (Opsional)'),
        'https://example.com/foto-profil.png',
      );
      await tester.ensureVisible(find.text('Simpan'));
      await tester.tap(find.text('Simpan'));
      await tester.pumpAndSettle();

      expect(find.text('Profil berhasil disimpan!'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Pastikan data yang diperbarui tampil di halaman profil.
      expect(find.text('Pengguna Uji'), findsOneWidget);
      expect(find.text('2500001234'), findsOneWidget);

      // Uji navigasi ke form Bantuan Login & Kendala Akun.
      await tester.ensureVisible(find.text('Bantuan Login & Kendala Akun'));
      await tester.tap(find.text('Bantuan Login & Kendala Akun'));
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

      await tester.ensureVisible(find.text('Kirim Permohonan'));
      await tester.tap(find.text('Kirim Permohonan'));
      await tester.pumpAndSettle();

      expect(find.text('Permohonan Bantuan Diterima'), findsOneWidget);
    },
  );
}
