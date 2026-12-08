import 'package:flutter/material.dart';
import '../features/loans/data/loan_service.dart';
import '../features/loans/presentation/loan_list_page.dart';

void main() => runApp(const MaterialApp(home: LoanScreen()));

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

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LoanListPage(role: role),
          ),
        );
      },
    );
  }
}