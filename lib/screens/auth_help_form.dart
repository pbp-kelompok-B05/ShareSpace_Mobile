import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/auth_api_client.dart';

/// Halaman formulir permohonan bantuan login / kendala akun (Modul 1).
class AuthHelpFormPage extends StatefulWidget {
  const AuthHelpFormPage({super.key});

  @override
  State<AuthHelpFormPage> createState() => _AuthHelpFormPageState();
}

class _AuthHelpFormPageState extends State<AuthHelpFormPage> {
  final _formKey = GlobalKey<FormState>();
  String _emailOrUsername = '';
  String _contactEmail = '';
  String _issueType = 'forgot_password';
  String _message = '';
  bool _isSubmitting = false;

  static const Map<String, String> _issueTypes = {
    'forgot_password': 'Lupa Password Akun Lokal',
    'account_locked': 'Akun Terkunci / Dinonaktifkan',
    'other': 'Kendala Login Lainnya',
  };

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final detailMessage = await context
          .read<AuthApiClient>()
          .submitHelpRequest(
            emailOrUsername: _emailOrUsername,
            contactEmail: _contactEmail,
            issueType: _issueType,
            message: _message,
          );
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
      });

      final savedAccount = _emailOrUsername.trim();
      final savedContact = _contactEmail.trim();
      final savedIssueLabel = _issueTypes[_issueType] ?? _issueType;

      await showDialog<void>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Permohonan Bantuan Diterima'),
            content: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(detailMessage),
                  const SizedBox(height: 12),
                  Text('Akun: $savedAccount'),
                  const SizedBox(height: 4),
                  Text('Email Kontak: $savedContact'),
                  const SizedBox(height: 4),
                  Text('Jenis Kendala: $savedIssueLabel'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK'),
              ),
            ],
          );
        },
      );

      if (!mounted) return;
      _formKey.currentState!.reset();
      setState(() {
        _emailOrUsername = '';
        _contactEmail = '';
        _issueType = 'forgot_password';
        _message = '';
      });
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

    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan Kendala Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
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
                        'Bantuan Kendala Login',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Kirimkan rincian akun dan kendala login Anda ke tim admin ShareSpace.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 14),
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
                              Icons.info_outline,
                              size: 18,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Catatan untuk Pengguna SSO UI & Google: akun yang terdaftar lewat Google atau SSO UI tidak memerlukan password lokal.',
                                style: textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // === Username atau Email Akun ===
                      TextFormField(
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Username atau Email Akun',
                          hintText:
                              'Contoh: nama.pengguna atau pengguna@example.com',
                          prefixIcon: Icon(Icons.person_search_outlined),
                        ),
                        onChanged: (value) => _emailOrUsername = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Username atau email akun tidak boleh kosong!';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // === Email Kontak Aktif ===
                      TextFormField(
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Email Kontak Aktif',
                          hintText: 'pengguna@example.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        onChanged: (value) => _contactEmail = value,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Email kontak aktif tidak boleh kosong!';
                          }
                          if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(trimmed)) {
                            return 'Masukkan format email kontak yang valid!';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // === Jenis Kendala ===
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Jenis Kendala',
                          prefixIcon: Icon(Icons.category_outlined),
                        ),
                        initialValue: _issueType,
                        items: _issueTypes.entries
                            .map(
                              (entry) => DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text(
                                  entry.value,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: _isSubmitting
                            ? null
                            : (newValue) {
                                if (newValue != null) {
                                  setState(() {
                                    _issueType = newValue;
                                  });
                                }
                              },
                      ),
                      const SizedBox(height: 16),

                      // === Detail Kendala ===
                      TextFormField(
                        maxLines: 4,
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'Detail Kendala',
                          hintText: 'Ceritakan kendala yang Anda alami saat mencoba masuk...',
                          prefixIcon: Icon(Icons.description_outlined),
                          alignLabelWithHint: true,
                        ),
                        onChanged: (value) => _message = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Detail kendala tidak boleh kosong!';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // === Tombol Kirim Permohonan ===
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
                            : const Text('Kirim Permohonan Bantuan'),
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
