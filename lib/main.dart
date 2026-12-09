import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/auth_api_client.dart';
import 'services/auth_state.dart';
import 'theme/app_theme.dart';
import 'widgets/app_shell.dart';

void main() {
  runApp(ShareSpaceApp(authApiClient: AuthApiClient()));
}

class ShareSpaceApp extends StatelessWidget {
  const ShareSpaceApp({super.key, this.authApiClient});

  final AuthApiClient? authApiClient;

  @override
  Widget build(BuildContext context) {
    final client = authApiClient ?? AuthApiClient();
    return MultiProvider(
      providers: [
        Provider<AuthApiClient>.value(value: client),
        ChangeNotifierProvider<AuthState>(create: (_) => AuthState(client)),
      ],
      child: MaterialApp(
        title: 'ShareSpace',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const AppShell(),
      ),
    );
  }
}
