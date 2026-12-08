import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sharespace_mobile/screens/cod_schedule_screen.dart';

import '../features/items/presentation/items_page.dart';
import '../screens/auth_profile_page.dart';
import '../screens/cod_screen.dart';
import '../screens/loan_screen.dart';
import '../screens/login_screen.dart';
import '../screens/review_screen.dart';
import '../services/auth_state.dart';
import 'app_drawer.dart';

/// Kerangka aplikasi: AppBar + drawer + halaman modul terpilih.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppModule _selected = AppModule.items;

  Widget _pageFor(AppModule module, {required bool isLoggedIn}) =>
      switch (module) {
        AppModule.auth =>
          isLoggedIn
              ? const AuthProfilePage(showAppBar: false)
              : const LoginScreen(showAppBar: false),
        AppModule.items => const ItemsPage(),
        AppModule.loans => const LoanScreen(showAppBar: false),
        AppModule.cod => const CodScreen(),
        AppModule.reviews => const ReviewScreen(),
        AppModule.codschedule => const CodScheduleScreen(),
      };

  Future<void> _handleLogout() async {
    await context.read<AuthState>().logout();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Berhasil keluar dari akun.')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthState>().isLoggedIn;
    return Scaffold(
      appBar: AppBar(
        title: Text(_selected.title),
        actions: [
          if (isLoggedIn)
            IconButton(
              tooltip: 'Keluar',
              onPressed: _handleLogout,
              icon: const Icon(Icons.logout),
            ),
        ],
      ),
      drawer: AppDrawer(
        selected: _selected,
        onSelect: (module) => setState(() => _selected = module),
      ),
      body: _pageFor(_selected, isLoggedIn: isLoggedIn),
    );
  }
}
