import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_api_client.dart';
import '../services/auth_state.dart';

/// Halaman pencarian pengguna ShareSpace (search-only dengan debounced search).
class PublicProfilesScreen extends StatefulWidget {
  const PublicProfilesScreen({super.key});

  @override
  State<PublicProfilesScreen> createState() => _PublicProfilesScreenState();
}

class _PublicProfilesScreenState extends State<PublicProfilesScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  List<PublicUserProfile> _profiles = const [];
  bool _hasSearched = false;
  bool _isLoading = false;
  String? _error;
  int _requestSeq = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      setState(() {
        _requestSeq += 1;
        _profiles = const [];
        _hasSearched = false;
        _isLoading = false;
        _error = null;
      });
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) {
        _fetchProfiles(query: trimmed);
      }
    });
  }

  Future<void> _fetchProfiles({String? query}) async {
    final keyword = (query ?? _searchController.text).trim();
    if (keyword.isEmpty) {
      setState(() {
        _profiles = const [];
        _hasSearched = false;
        _isLoading = false;
        _error = null;
      });
      return;
    }

    final token = context.read<AuthState>().token;
    final seq = ++_requestSeq;
    if (token == null) {
      setState(() {
        _error = 'Silakan masuk terlebih dahulu untuk mencari pengguna.';
        _isLoading = false;
        _hasSearched = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _error = null;
    });

    try {
      final results = await context.read<AuthApiClient>().fetchPublicProfiles(
        token: token,
        query: keyword,
      );
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _profiles = results;
        _isLoading = false;
      });
    } on AuthApiException catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Cari Pengguna ShareSpace')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) {
                    _debounce?.cancel();
                    _fetchProfiles(query: value);
                  },
                  decoration: InputDecoration(
                    labelText: 'Cari nama atau username',
                    hintText: 'Ketik kata kunci pencarian...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _searchController.clear();
                              _onSearchChanged('');
                            },
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: !_hasSearched
                      ? Center(
                          key: ValueKey('idle-$_requestSeq'),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_search_outlined,
                                  size: 44,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Ketik nama atau username pada kolom pencarian untuk menemukan pengguna ShareSpace.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _isLoading
                      ? Center(
                          key: ValueKey('loading-$_requestSeq'),
                          child: const CircularProgressIndicator(),
                        )
                      : _error != null
                      ? Center(
                          key: ValueKey('error-$_requestSeq'),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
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
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  onPressed: () => _fetchProfiles(),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Coba Lagi'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _profiles.isEmpty
                      ? Center(
                          key: ValueKey('empty-$_requestSeq'),
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Pengguna tidak ditemukan.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          key: ValueKey('list-$_requestSeq'),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                          itemCount: _profiles.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, index) {
                            final user = _profiles[index];
                            return Card(
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: scheme.primary,
                                  foregroundColor: scheme.onPrimary,
                                  child: Text(_initials(user.displayName)),
                                ),
                                title: Text(
                                  user.displayName,
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  '@${user.username} • ${user.authProviderDisplay}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (user.isVerified)
                                      Icon(
                                        Icons.verified_outlined,
                                        size: 18,
                                        color: scheme.primary,
                                      ),
                                    const SizedBox(width: 4),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                                onTap: () {
                                  Navigator.push<void>(
                                    context,
                                    MaterialPageRoute<void>(
                                      builder: (_) => PublicProfileDetailScreen(
                                        username: user.username,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Halaman detail profil publik dan reputasi pengguna tertentu.
class PublicProfileDetailScreen extends StatefulWidget {
  const PublicProfileDetailScreen({super.key, required this.username});

  final String username;

  @override
  State<PublicProfileDetailScreen> createState() =>
      _PublicProfileDetailScreenState();
}

class _PublicProfileDetailScreenState extends State<PublicProfileDetailScreen> {
  PublicUserProfile? _profile;
  bool _isLoading = true;
  String? _error;
  int _requestSeq = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadDetail();
      }
    });
  }

  Future<void> _loadDetail() async {
    final seq = ++_requestSeq;
    final token = context.read<AuthState>().token;
    if (token == null) {
      setState(() {
        _error = 'Silakan masuk terlebih dahulu untuk melihat profil pengguna.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final result = await context
          .read<AuthApiClient>()
          .fetchPublicProfileDetail(widget.username, token: token);
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _profile = result;
        _isLoading = false;
      });
    } on AuthApiException catch (e) {
      if (!mounted || seq != _requestSeq) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'SS';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('@${widget.username}')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: _isLoading
            ? Center(
                key: ValueKey('detail-loading-$_requestSeq'),
                child: const CircularProgressIndicator(),
              )
            : _error != null
            ? Center(
                key: ValueKey('detail-error-$_requestSeq'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline, size: 40, color: scheme.error),
                      const SizedBox(height: 12),
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _loadDetail,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              )
            : _buildContent(context, _profile!, scheme, textTheme),
      ),
    );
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

  Widget _buildContent(
    BuildContext context,
    PublicUserProfile profile,
    ColorScheme scheme,
    TextTheme textTheme,
  ) {
    final rep = profile.reputation ?? ReputationSummary.empty;
    final hasScore = rep.trustScore != null;
    final scoreRatio = hasScore ? (rep.trustScore!.clamp(0, 100)) / 100.0 : 0.0;
    final ratingLabel = rep.averageRating != null
        ? '${rep.averageRating!.toStringAsFixed(1)} / 5.0'
        : '- / 5.0';
    final hasBadges = profile.isVerified || profile.isExternalAuth;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            child: Text(
                              _initials(profile.displayName),
                              style: textTheme.titleLarge?.copyWith(
                                color: scheme.onPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.displayName,
                                  style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  profile.dateJoined != null
                                      ? '@${profile.username} • Anggota sejak ${_formatDate(profile.dateJoined!)}'
                                      : '@${profile.username}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                if (hasBadges) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      if (profile.isVerified)
                                        const Chip(
                                          label: Text('Terverifikasi'),
                                        ),
                                      if (profile.isExternalAuth)
                                        Chip(
                                          label: Text(
                                            profile.authProviderDisplay,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Text(
                        'Informasi kontak dan alamat domisili pengguna dijaga kerahasiaannya untuk keamanan dan privasi komunitas.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                color: scheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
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
                          Text(
                            ratingLabel,
                            style: textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: scheme.onPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Text(
                            hasScore ? '${rep.trustScore} / 100' : '-',
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: scheme.onPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              rep.trustLevel,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (hasScore) ...[
                        const SizedBox(height: 8),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0, end: scoreRatio),
                          duration: const Duration(milliseconds: 450),
                          builder: (context, value, _) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: value,
                                minHeight: 8,
                                backgroundColor: scheme.onPrimary.withValues(
                                  alpha: 0.22,
                                ),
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
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              color: scheme.primary,
                            ),
                            const SizedBox(height: 4),
                            Text('Dipinjamkan', style: textTheme.labelSmall),
                            Text(
                              '${rep.ownedItemsCount} Barang',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Icon(
                              Icons.check_circle_outline,
                              color: scheme.primary,
                            ),
                            const SizedBox(height: 4),
                            Text('Selesai', style: textTheme.labelSmall),
                            Text(
                              '${rep.completedLoansCount} Selesai',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Icon(Icons.forum_outlined, color: scheme.primary),
                            const SizedBox(height: 4),
                            Text('Ulasan', style: textTheme.labelSmall),
                            Text(
                              '${rep.reviewsCount} Ulasan',
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
