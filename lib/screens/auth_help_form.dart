import 'package:flutter/material.dart';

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

  static const Map<String, String> _issueTypes = {
    'forgot_password': 'Lupa Password Akun Lokal',
    'account_locked': 'Akun Terkunci / Dinonaktifkan',
    'other': 'Kendala Login Lainnya',
  };

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final savedAccount = _emailOrUsername.trim();
    final savedContact = _contactEmail.trim();
    final savedIssueLabel = _issueTypes[_issueType] ?? _issueType;
    final savedMessage = _message.trim();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Permohonan Bantuan Diterima'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Jika akun terdaftar pada sistem, tim admin akan menghubungi email kontak yang Anda cantumkan.',
                ),
                const SizedBox(height: 12),
                Text('Akun: $savedAccount'),
                const SizedBox(height: 4),
                Text('Email Kontak: $savedContact'),
                const SizedBox(height: 4),
                Text('Jenis Kendala: $savedIssueLabel'),
                const SizedBox(height: 4),
                Text('Detail: $savedMessage'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _formKey.currentState!.reset();
                setState(() {
                  _emailOrUsername = '';
                  _contactEmail = '';
                  _issueType = 'forgot_password';
                  _message = '';
                });
              },
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Bantuan Login & Kendala Akun')),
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
                        'Laporkan Kendala Akun',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Isi formulir berikut jika Anda mengalami kendala saat masuk ke akun ShareSpace.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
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
                        onChanged: (newValue) {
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
                        onPressed: _submit,
                        child: const Text('Kirim Permohonan'),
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
