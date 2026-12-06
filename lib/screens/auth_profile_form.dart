import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../services/auth_api_client.dart';
import '../services/auth_state.dart';

/// Halaman formulir ubah profil & kontak (selaras dengan `edit_profile_content.html` web).
class AuthProfileFormPage extends StatefulWidget {
  const AuthProfileFormPage({super.key, required this.initialProfile});

  final UserProfile initialProfile;

  @override
  State<AuthProfileFormPage> createState() => _AuthProfileFormPageState();
}

class _AuthProfileFormPageState extends State<AuthProfileFormPage> {
  final _formKey = GlobalKey<FormState>();
  late String _fullName;
  late String _npm;
  late String _phoneNumber;
  late String _address;
  late String _profilePictureUrl;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _fullName = widget.initialProfile.fullName;
    _npm = widget.initialProfile.npm;
    _phoneNumber = widget.initialProfile.phoneNumber;
    _address = widget.initialProfile.address;
    _profilePictureUrl = widget.initialProfile.profilePictureUrl;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final token = context.read<AuthState>().token;
    if (token == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Sesi tidak valid. Silakan masuk kembali.'),
          ),
        );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final updated = await context.read<AuthApiClient>().updateMyProfile(
        token: token,
        fullName: _fullName,
        npm: _npm,
        phoneNumber: _phoneNumber,
        address: _address,
        profilePictureUrl: _profilePictureUrl,
        includeNpm: !widget.initialProfile.isSsoUi,
      );
      if (!mounted) return;
      context.read<AuthState>().updateCachedProfile(updated);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Profil berhasil diperbarui.')),
        );
      if (Navigator.canPop(context)) {
        Navigator.pop(context, updated);
      }
    } on AuthApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isSsoUi = widget.initialProfile.isSsoUi;

    return Scaffold(
      appBar: AppBar(title: const Text('Ubah profil & kontak')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'PENGATURAN AKUN',
                        style: textTheme.labelSmall?.copyWith(
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Ubah profil & kontak',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Perbarui identitas, kontak, dan alamat domisili agar proses peminjaman barang berjalan lancar.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // === Bagian 1: Identitas Diri ===
                      Text(
                        'Identitas Diri',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Nama dan foto yang akan tampil pada ulasan dan barang yang kamu pinjamkan.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        initialValue: _fullName,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nama Lengkap',
                          hintText: 'Masukkan nama lengkap Anda',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        onChanged: (value) => _fullName = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Nama lengkap tidak boleh kosong!';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        initialValue: _npm,
                        readOnly: isSsoUi,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'Nomor Pokok Mahasiswa (NPM)',
                          hintText: 'Contoh: 2500000000',
                          helperText: isSsoUi
                              ? 'NPM diverifikasi via SSO UI dan tidak dapat diubah.'
                              : 'Opsional untuk akun lokal, hanya angka.',
                          prefixIcon: const Icon(Icons.badge_outlined),
                        ),
                        onChanged: (value) => _npm = value,
                        validator: (value) {
                          if (isSsoUi) return null;
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isNotEmpty &&
                              !RegExp(r'^\d+$').hasMatch(trimmed)) {
                            return 'NPM hanya boleh memuat angka.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        initialValue: _profilePictureUrl,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'URL Foto Profil (Opsional)',
                          hintText: 'https://example.com/foto-profil.jpg',
                          prefixIcon: Icon(Icons.link_outlined),
                        ),
                        onChanged: (value) => _profilePictureUrl = value,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isNotEmpty &&
                              !(trimmed.startsWith('http://') ||
                                  trimmed.startsWith('https://'))) {
                            return 'URL foto profil harus diawali dengan http:// atau https://.';
                          }
                          return null;
                        },
                      ),
                      const Divider(height: 32),

                      // === Bagian 2: Kontak & Titik Temu COD ===
                      Text(
                        'Kontak & Titik Temu COD',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Informasi untuk mempermudah komunikasi dan kesepakatan serah terima barang.',
                        style: textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),

                      TextFormField(
                        initialValue: _phoneNumber,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nomor Telepon',
                          hintText: 'Contoh: 081200000000',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        onChanged: (value) => _phoneNumber = value,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isNotEmpty &&
                              !RegExp(r'^[0-9+\-\s()]+$').hasMatch(trimmed)) {
                            return 'Nomor telepon hanya boleh memuat angka dan karakter pemisah (+, -, spasi, tanda kurung).';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      TextFormField(
                        initialValue: _address,
                        maxLines: 3,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (!_isSubmitting) _submit();
                        },
                        decoration: const InputDecoration(
                          labelText: 'Domisili / Alamat Kost',
                          hintText: 'Contoh: Beji, Depok, Jawa Barat',
                          prefixIcon: Icon(Icons.home_outlined),
                          alignLabelWithHint: true,
                        ),
                        onChanged: (value) => _address = value,
                      ),
                      const SizedBox(height: 16),

                      // === Catatan Privasi (selaras web) ===
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.secondary.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: scheme.outline),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.shield_outlined,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Privasi & Keamanan: Nomor telepon dan alamat lengkapmu bersifat privat dan tidak ditampilkan secara bebas di profil publik.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),

                      // === Tombol Aksi ===
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: _isSubmitting
                            ? SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: scheme.onPrimary,
                                ),
                              )
                            : const Text('Simpan perubahan'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(9),
                          ),
                        ),
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.pop(context),
                        child: const Text('Batal'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
