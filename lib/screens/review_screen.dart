import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/review/data/review_service.dart';
import '../features/review/presentation/reports_tab.dart';
import '../features/review/presentation/reputation_view.dart';
import '../features/review/presentation/review_common.dart';
import '../features/review/presentation/reviews_tab.dart';
import '../services/auth_state.dart';
import '../widgets/auth_guard.dart';

/// Halaman Modul 5: Review, Reputasi & Laporan.
///
/// Semua data membutuhkan login, jadi pengguna tamu melihat ajakan masuk.
class ReviewScreen extends StatefulWidget {
  const ReviewScreen({super.key, this.service});

  /// Dapat diganti di tes; default memakai backend dari `ApiConfig`.
  final ReviewService? service;

  @override
  State<ReviewScreen> createState() => _ReviewScreenState();
}

class _ReviewScreenState extends State<ReviewScreen> {
  late final ReviewService _service = widget.service ?? ReviewService();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final token = auth.token;
    final username = auth.username;
    if (token == null || username == null) {
      return const _LoginPrompt();
    }
    final session = ReviewSession(
      service: _service,
      token: token,
      username: username,
    );
    return DefaultTabController(
      // Key memaksa tab dibuat ulang saat akun berganti.
      key: ValueKey(token),
      length: 3,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: const _PillTabBar(),
          ),
          Expanded(
            child: TabBarView(
              children: [
                ReputationView(
                  session: session,
                  username: username,
                  header: UserLookupField(session: session),
                ),
                ReviewsTab(session: session),
                ReportsTab(session: session),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PillTabBar extends StatelessWidget {
  const _PillTabBar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outline),
      ),
      child: TabBar(
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: scheme.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        labelColor: scheme.onPrimary,
        unselectedLabelColor: scheme.onSurfaceVariant,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        splashBorderRadius: BorderRadius.circular(10),
        tabs: const [
          Tab(height: 40, text: 'Reputasi'),
          Tab(height: 40, text: 'Ulasan'),
          Tab(height: 40, text: 'Laporan'),
        ],
      ),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              const Text(
                'Masuk untuk melihat reputasi, ulasan, dan laporanmu.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => ensureLoggedIn(context),
                icon: const Icon(Icons.login),
                label: const Text('Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
