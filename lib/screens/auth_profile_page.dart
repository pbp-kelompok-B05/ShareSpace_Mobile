import 'package:flutter/material.dart';

import 'auth_help_form.dart';
import 'auth_profile_form.dart';

/// Halaman Profil & Akun (Modul 1: Autentikasi & Manajemen Akun).
class AuthProfilePage extends StatefulWidget {
  const AuthProfilePage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<AuthProfilePage> createState() => _AuthProfilePageState();
}

class _AuthProfilePageState extends State<AuthProfilePage> {
  String _fullName = 'Pengguna ShareSpace';
  final String _username = 'nama.pengguna';
  final String _email = 'pengguna@example.com';
  String _npm = '2500000000';
  final String _authProvider = 'Lokal';
  final bool _isVerified = true;
  String _phoneNumber = '081200000000';
  String _address = 'Depok, Jawa Barat';
  String _profilePictureUrl = '';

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

  Future<void> _openEditProfileForm() async {
    final updatedProfile = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute<Map<String, String>>(
        builder: (context) => AuthProfileFormPage(
          initialFullName: _fullName,
          initialNpm: _npm,
          initialPhoneNumber: _phoneNumber,
          initialAddress: _address,
          initialProfilePictureUrl: _profilePictureUrl,
        ),
      ),
    );

    if (updatedProfile != null && mounted) {
      setState(() {
        _fullName = updatedProfile['full_name'] ?? _fullName;
        _npm = updatedProfile['npm'] ?? _npm;
        _phoneNumber = updatedProfile['phone_number'] ?? _phoneNumber;
        _address = updatedProfile['address'] ?? _address;
        _profilePictureUrl =
            updatedProfile['profile_picture_url'] ?? _profilePictureUrl;
      });
    }
  }

  void _openHelpForm() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (context) => const AuthHelpFormPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final content = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // === Kartu Identitas & Informasi Akun ===
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: scheme.primary,
                            foregroundColor: scheme.onPrimary,
                            child: Text(
                              _getInitials(_fullName),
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
                                  _fullName,
                                  style: textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '@$_username • $_email',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    _StatusPill(
                                      icon: _isVerified
                                          ? Icons.verified_outlined
                                          : Icons.hourglass_empty,
                                      label: _isVerified
                                          ? 'Akun Terverifikasi'
                                          : 'Belum Terverifikasi',
                                      backgroundColor: scheme.secondary,
                                      foregroundColor: scheme.onSecondary,
                                    ),
                                    _StatusPill(
                                      icon: Icons.lock_outline,
                                      label: 'Autentikasi: $_authProvider',
                                      backgroundColor: scheme.surface,
                                      foregroundColor: scheme.onSurface,
                                      borderColor: scheme.outline,
                                    ),
                                  ],
                                ),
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
                      _ProfileDetailRow(
                        icon: Icons.badge_outlined,
                        label: 'NPM',
                        value: _npm.isEmpty ? '-' : _npm,
                      ),
                      const SizedBox(height: 10),
                      _ProfileDetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Nomor Kontak',
                        value: _phoneNumber.isEmpty ? '-' : _phoneNumber,
                      ),
                      const SizedBox(height: 10),
                      _ProfileDetailRow(
                        icon: Icons.home_outlined,
                        label: 'Domisili / Kost',
                        value: _address.isEmpty ? '-' : _address,
                      ),
                      if (_profilePictureUrl.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        _ProfileDetailRow(
                          icon: Icons.link_outlined,
                          label: 'URL Foto Profil',
                          value: _profilePictureUrl,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // === Kartu Trust Score & Reputasi ===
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
                              'Trust Score & Reputasi',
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
                            child: Text(
                              'Sangat Terpercaya',
                              style: textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '92 / 100',
                        style: textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: 0.92,
                          minHeight: 8,
                          backgroundColor: scheme.onPrimary.withValues(
                            alpha: 0.22,
                          ),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            scheme.onPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Rekam jejak peminjaman dan pengembalian yang baik meningkatkan kepercayaan di komunitas ShareSpace.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onPrimary.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // === Ringkasan Statistik Reputasi ===
              const Row(
                children: [
                  Expanded(
                    child: _ReputationStatCard(
                      title: 'Rata-rata Rating',
                      content: '4,9 / 5,0',
                      icon: Icons.star_outline,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _ReputationStatCard(
                      title: 'Total Ulasan',
                      content: '12 Ulasan',
                      icon: Icons.forum_outlined,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _ReputationStatCard(
                      title: 'Pinjaman Selesai',
                      content: '18 Transaksi',
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // === Aksi Pengelolaan Akun ===
              FilledButton.icon(
                onPressed: _openEditProfileForm,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit Profil Pengguna'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  side: BorderSide(color: scheme.primary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                onPressed: _openHelpForm,
                icon: const Icon(Icons.help_outline),
                label: const Text('Bantuan Login & Kendala Akun'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!widget.showAppBar) {
      return content;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Akun')),
      body: content,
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
          width: 118,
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
