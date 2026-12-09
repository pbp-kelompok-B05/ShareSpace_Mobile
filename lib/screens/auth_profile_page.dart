import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_api_client.dart';
import '../services/auth_state.dart';
import 'auth_profile_form.dart';
import 'public_profiles_screen.dart';

/// Halaman Profil Saya (Modul 1: Autentikasi & Manajemen Akun).
/// Konsep, label, dan perilaku diselaraskan dengan ShareSpace Web (`profile_content.html`).
class AuthProfilePage extends StatefulWidget {
  const AuthProfilePage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<AuthProfilePage> createState() => _AuthProfilePageState();
}

class _AuthProfilePageState extends State<AuthProfilePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<AuthState>().loadMyProfile();
      }
    });
  }

  static const List<String> _bulan = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    return '${local.day} ${_bulan[local.month - 1]} ${local.year}';
  }

  String _formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${_formatDate(local)}, $hh:$mm';
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) {
      return 'SS';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  Future<void> _openEditProfileForm(UserProfile profile) async {
    final updatedProfile = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute<UserProfile>(
        builder: (context) => AuthProfileFormPage(initialProfile: profile),
      ),
    );

    if (updatedProfile != null && mounted) {
      context.read<AuthState>().updateCachedProfile(updatedProfile);
    }
  }

  void _openDirectory() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (context) => const PublicProfilesScreen(),
      ),
    );
  }

  Future<void> _confirmDeactivateAccount(UserProfile profile) async {
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nonaktifkan akun?'),
        content: Text(
          'Akun @${profile.username} akan dinonaktifkan dan Anda akan keluar dari sesi ini. '
          'Untuk mengaktifkan kembali akun, Anda dapat menghubungi admin melalui Bantuan Kendala Login.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Nonaktifkan'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final detail = await context.read<AuthState>().deactivateAccount();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(detail)));
    } on AuthApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Widget _buildAvatar(
    UserProfile profile,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final fallback = CircleAvatar(
      radius: 30,
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      child: Text(
        _getInitials(profile.displayName),
        style: textTheme.titleLarge?.copyWith(
          color: scheme.onPrimary,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    if (profile.profilePictureUrl.isEmpty) {
      return fallback;
    }

    return ClipOval(
      child: Image.network(
        profile.profilePictureUrl,
        width: 60,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  Widget _buildIdentityCard(
    UserProfile profile,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final hasBadges = profile.isVerified || profile.isExternalAuth;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildAvatar(profile, scheme, textTheme),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.displayName,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        profile.email.isNotEmpty
                            ? '@${profile.username} • ${profile.email}'
                            : '@${profile.username}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (profile.dateJoined != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          'Anggota sejak ${_formatDate(profile.dateJoined!)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (hasBadges) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            if (profile.isVerified)
                              _StatusPill(
                                icon: Icons.verified_outlined,
                                label: 'Terverifikasi',
                                backgroundColor: scheme.secondary,
                                foregroundColor: scheme.onSecondary,
                              ),
                            if (profile.isExternalAuth)
                              _StatusPill(
                                icon: Icons.lock_outline,
                                label: profile.authProviderDisplay,
                                backgroundColor: scheme.surface,
                                foregroundColor: scheme.onSurface,
                                borderColor: scheme.outline,
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 28),
            Text(
              'Informasi Akun',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            if (profile.npm.isNotEmpty) ...[
              _ProfileDetailRow(
                icon: Icons.badge_outlined,
                label: 'NPM',
                value: profile.npm,
              ),
              const SizedBox(height: 10),
            ],
            _ProfileDetailRow(
              icon: Icons.phone_outlined,
              label: 'Nomor Telepon',
              value: profile.phoneNumber.isEmpty
                  ? 'Belum diatur'
                  : profile.phoneNumber,
            ),
            const SizedBox(height: 10),
            _ProfileDetailRow(
              icon: Icons.home_outlined,
              label: 'Domisili / Alamat Kost',
              value: profile.address.isEmpty ? 'Belum diatur' : profile.address,
            ),
            const SizedBox(height: 10),
            _ProfileDetailRow(
              icon: Icons.access_time_outlined,
              label: 'Sesi Login Terakhir',
              value: profile.lastLogin != null
                  ? _formatDateTime(profile.lastLogin!)
                  : 'Baru saja',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustScoreCard(
    UserProfile profile,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final rep = profile.reputation;
    final hasScore = rep.trustScore != null;
    final scoreRatio = hasScore ? (rep.trustScore!.clamp(0, 100)) / 100.0 : 0.0;
    final ratingLabel = rep.averageRating != null
        ? '${rep.averageRating!.toStringAsFixed(1)} / 5.0'
        : '- / 5.0';

    return Card(
      color: scheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Trust Score',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: scheme.onPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.onPrimary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 14,
                        color: scheme.onPrimary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        ratingLabel,
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  hasScore ? '${rep.trustScore} / 100' : '-',
                  style: textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: scheme.onPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.onPrimary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      rep.trustLevel,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (hasScore) ...[
              const SizedBox(height: 10),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: scoreRatio),
                duration: const Duration(milliseconds: 450),
                builder: (context, value, _) {
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: scheme.onPrimary.withValues(alpha: 0.22),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        scheme.onPrimary,
                      ),
                    ),
                  );
                },
              ),
            ],
            if (rep.trustDescription.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                rep.trustDescription,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onPrimary.withValues(alpha: 0.9),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildActivityStatsGrid(UserProfile profile, {required bool isWide}) {
    final rep = profile.reputation;
    final cards = [
      _ReputationStatCard(
        title: 'Barang Dipinjamkan',
        content: '${rep.ownedItemsCount} Barang',
        icon: Icons.inventory_2_outlined,
      ),
      _ReputationStatCard(
        title: 'Barang Dipinjam',
        content: '${rep.borrowedLoansCount} Kali',
        icon: Icons.shopping_bag_outlined,
      ),
      _ReputationStatCard(
        title: 'Transaksi Selesai',
        content: '${rep.completedLoansCount} Selesai',
        icon: Icons.check_circle_outline,
      ),
      _ReputationStatCard(
        title: 'Ulasan Diterima',
        content: '${rep.reviewsCount} Ulasan',
        icon: Icons.forum_outlined,
      ),
    ];

    if (isWide) {
      return Row(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: cards[i]),
          ],
        ],
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: cards[0]),
            const SizedBox(width: 10),
            Expanded(child: cards[1]),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: cards[2]),
            const SizedBox(width: 10),
            Expanded(child: cards[3]),
          ],
        ),
      ],
    );
  }

  Widget _buildActionsSection(UserProfile profile, ColorScheme scheme) {
    final outlinedStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      side: BorderSide(color: scheme.primary),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          onPressed: () => _openEditProfileForm(profile),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Ubah profil'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: outlinedStyle,
          onPressed: _openDirectory,
          icon: const Icon(Icons.person_search_outlined),
          label: const Text('Cari Pengguna ShareSpace'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: scheme.error,
            side: BorderSide(color: scheme.error),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
          ),
          onPressed: () => _confirmDeactivateAccount(profile),
          icon: const Icon(Icons.person_off_outlined),
          label: const Text('Nonaktifkan akun'),
        ),
      ],
    );
  }

  Widget _buildProfileBody(
    UserProfile profile,
    ColorScheme scheme,
    TextTheme textTheme,
    bool isRefreshing,
  ) {
    return RefreshIndicator(
      onRefresh: () =>
          context.read<AuthState>().loadMyProfile(forceRefresh: true),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 720;
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isWide ? 960 : 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // === Header Profil Saya + Tombol Sinkronkan (selaras web) ===
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PROFIL',
                              style: textTheme.labelSmall?.copyWith(
                                letterSpacing: 1.2,
                                fontWeight: FontWeight.bold,
                                color: scheme.primary,
                              ),
                            ),
                            Text(
                              'Profil saya',
                              style: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                        OutlinedButton.icon(
                          onPressed: isRefreshing
                              ? null
                              : () => context.read<AuthState>().loadMyProfile(
                                  forceRefresh: true,
                                ),
                          icon: isRefreshing
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.sync, size: 18),
                          label: const Text('Sinkronkan'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // === Kartu Identitas & Trust Score ===
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 12,
                            child: _buildIdentityCard(
                              profile,
                              scheme,
                              textTheme,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 9,
                            child: _buildTrustScoreCard(
                              profile,
                              scheme,
                              textTheme,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _buildIdentityCard(profile, scheme, textTheme),
                      const SizedBox(height: 16),
                      _buildTrustScoreCard(profile, scheme, textTheme),
                    ],
                    const SizedBox(height: 16),

                    // === Banner Statistik Aktivitas Pengguna ===
                    _buildActivityStatsGrid(profile, isWide: isWide),
                    const SizedBox(height: 20),

                    // === Tombol Aksi Profil ===
                    _buildActionsSection(profile, scheme),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<AuthState>();
    final profile = authState.cachedProfile;

    final Widget body = AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: profile != null
          ? KeyedSubtree(
              key: ValueKey('profile-${profile.id}-${profile.fullName}'),
              child: _buildProfileBody(
                profile,
                scheme,
                textTheme,
                authState.isLoadingProfile,
              ),
            )
          : authState.profileError != null
          ? Center(
              key: const ValueKey('profile-error'),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 40,
                            color: scheme.error,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            authState.profileError!,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            onPressed: () => context
                                .read<AuthState>()
                                .loadMyProfile(forceRefresh: true),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Coba Lagi'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const Center(
              key: ValueKey('profile-loading'),
              child: CircularProgressIndicator(),
            ),
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil saya')),
      body: body,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: borderColor != null ? Border.all(color: borderColor!) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foregroundColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: foregroundColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReputationStatCard extends StatelessWidget {
  const _ReputationStatCard({
    required this.title,
    required this.content,
    required this.icon,
  });

  final String title;
  final String content;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          children: [
            Icon(icon, size: 22, color: scheme.primary),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              content,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetailRow extends StatelessWidget {
  const _ProfileDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: scheme.primary),
        const SizedBox(width: 10),
        SizedBox(
          width: 145,
          child: Text(
            label,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
          ),
        ),
      ],
    );
  }
}
