import 'package:flutter/material.dart';
import '../features/loans/data/loan_service.dart';
import '../features/loans/presentation/loan_list_page.dart';
import 'package:provider/provider.dart';
import '../widgets/auth_guard.dart';
import '../services/auth_state.dart';

class LoanScreen extends StatelessWidget {
  const LoanScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  Widget build(BuildContext context) {
    final content = ListView(
    children: const [
      _LoanRole(
        title: 'Sebagai peminjam',
        icon: Icons.person_outline,
        role: LoanRole.borrower,
      ),
      _LoanRole(
        title: 'Sebagai pemilik barang',
        icon: Icons.inventory_2_outlined,
        role: LoanRole.lender,
      ),
    ],
  );

    if (!showAppBar) return content;

    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi Peminjaman')),
      body: content,
    );
  }
}

class _LoanRole extends StatelessWidget {
  const _LoanRole({
    required this.title,
    required this.icon,
    required this.role,
  });

  final String title;
  final IconData icon;
  final LoanRole role;

  Future _openLoanList(BuildContext context) async {
    // Periksa pengguna sudah login
    final loggedIn = await ensureLoggedIn(context);
    if (!context.mounted || !loggedIn) return;

    // Ambil token dari Auth
    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) return;

    Navigator.push( // Buka daftar transaksi
      context,
      MaterialPageRoute(
        builder: (context) {
          return LoanListPage(
            role: role,
            token: token,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openLoanList(context),
    );
  }
}