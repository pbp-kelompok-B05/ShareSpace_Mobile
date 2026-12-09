import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/items/data/item_service.dart';
import '../features/items/presentation/items_page.dart';
import '../screens/auth_profile_page.dart';
import '../screens/cod_screen.dart';
import '../screens/loan_screen.dart';
import '../screens/login_screen.dart';
import '../screens/review_screen.dart';
import '../services/auth_state.dart';
import '../widgets/auth_guard.dart';
import 'app_drawer.dart';
import 'sharespace_logo.dart';

/// Kerangka aplikasi: AppBar + drawer + halaman modul terpilih.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.itemService});

  /// Opsional untuk menyuntikkan [ItemService] palsu pada pengujian.
  final ItemService? itemService;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  AppModule _selected = AppModule.items;
  late final ItemService _itemService =
      widget.itemService ?? ItemService(authHeaders: _authHeaders);

  Future<Map<String, String>> _authHeaders() async {
    final token = context.read<AuthState>().token;
    if (token == null || token.isEmpty) return const {};
    return {'Authorization': 'Token $token'};
  }

  @override
  void dispose() {
    if (widget.itemService == null) _itemService.dispose();
    super.dispose();
  }

  Widget _pageFor(AppModule module, AuthState auth) => switch (module) {
    AppModule.auth =>
      auth.isLoggedIn
          ? const AuthProfilePage(showAppBar: false)
          : const LoginScreen(showAppBar: false),
    AppModule.items => ItemsPage(
      service: _itemService,
      isAuthenticated: auth.isLoggedIn,
      currentUserId: auth.cachedProfile?.id,
      currentUsername: auth.username,
      onLoginTap: () => setState(() => _selected = AppModule.auth),
    ),
    AppModule.loans => const LoanScreen(showAppBar: false),
    AppModule.cod => CodScreen(
      onLoginRequested: () {
        ensureLoggedIn(context);
      },
    ),
    AppModule.reviews => const ReviewScreen(),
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
    final auth = context.watch<AuthState>();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            const ShareSpaceLogo(size: 30),
            const SizedBox(width: 10),
            Flexible(
              child: Text(_selected.title, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          if (auth.isLoggedIn)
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
      body: _pageFor(_selected, auth),
    );
  }
}
