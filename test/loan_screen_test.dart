import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/screens/loan_screen.dart' show LoanScreen;
import 'package:sharespace_mobile/services/auth_api_client.dart';
import 'package:sharespace_mobile/services/auth_state.dart';

void main() {
  const roles = {
    'Sebagai peminjam': 'Sebagai peminjam.',
    'Sebagai pemilik barang': 'Sebagai pemilik barang.',
  };

  for (final role in roles.entries) {
    testWidgets('Buka alur ${role.key} dan kembali ke modul', (tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider<AuthState>(
          create: (_) => AuthState(AuthApiClient(), initialToken: 'token'),
          child: const MaterialApp(home: LoanScreen()),
        ),
      );
      expect(find.widgetWithText(AppBar, 'Transaksi Peminjaman'), findsOneWidget);

      await tester.tap(find.text(role.key));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, role.value), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, 'Transaksi Peminjaman'), findsOneWidget);
    });
  }
}
