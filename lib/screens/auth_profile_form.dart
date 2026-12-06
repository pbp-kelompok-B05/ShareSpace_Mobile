import 'package:flutter/material.dart';

/// Halaman formulir untuk mengubah data profil pengguna ShareSpace (Modul 1).
class AuthProfileFormPage extends StatefulWidget {
  const AuthProfileFormPage({
    super.key,
    this.initialFullName = '',
    this.initialNpm = '',
    this.initialPhoneNumber = '',
    this.initialAddress = '',
    this.initialProfilePictureUrl = '',
  });

  final String initialFullName;
  final String initialNpm;
  final String initialPhoneNumber;
  final String initialAddress;
  final String initialProfilePictureUrl;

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

  @override
  void initState() {
    super.initState();
    _fullName = widget.initialFullName;
    _npm = widget.initialNpm;
    _phoneNumber = widget.initialPhoneNumber;
    _address = widget.initialAddress;
    _profilePictureUrl = widget.initialProfilePictureUrl;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final savedName = _fullName.trim();
    final savedNpm = _npm.trim();
    final savedPhone = _phoneNumber.trim();
    final savedAddress = _address.trim();
    final savedPhotoUrl = _profilePictureUrl.trim();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Profil berhasil disimpan!'),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Nama Lengkap: $savedName'),
                const SizedBox(height: 4),
                Text('NPM: $savedNpm'),
                const SizedBox(height: 4),
                Text('Nomor Telepon: $savedPhone'),
                const SizedBox(height: 4),
                Text('Domisili / Kost: $savedAddress'),
                const SizedBox(height: 4),
                Text(
                  'URL Foto Profil: ${savedPhotoUrl.isEmpty ? '-' : savedPhotoUrl}',
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                if (Navigator.canPop(context)) {
                  Navigator.pop(context, <String, String>{
                    'full_name': savedName,
                    'npm': savedNpm,
                    'phone_number': savedPhone,
                    'address': savedAddress,
                    'profile_picture_url': savedPhotoUrl,
                  });
                } else {
                  _formKey.currentState!.reset();
                  setState(() {
                    _fullName = widget.initialFullName;
                    _npm = widget.initialNpm;
                    _phoneNumber = widget.initialPhoneNumber;
                    _address = widget.initialAddress;
                    _profilePictureUrl = widget.initialProfilePictureUrl;
                  });
                }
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
      appBar: AppBar(title: const Text('Edit Profil Pengguna')),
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
                        'Perbarui Informasi Profil',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Lengkapi data kontak dan domisili agar proses peminjaman barang lebih mudah.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // === Nama Lengkap ===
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

                      // === NPM ===
                      TextFormField(
                        initialValue: _npm,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Nomor Pokok Mahasiswa (NPM)',
                          hintText: 'Contoh: 2500000000',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        onChanged: (value) => _npm = value,
                        validator: (value) {
                          final trimmed = value?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'NPM tidak boleh kosong!';
                          }
                          if (!RegExp(r'^\d+$').hasMatch(trimmed)) {
                            return 'NPM hanya boleh memuat angka.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // === Nomor Telepon ===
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
                          if (trimmed.isEmpty) {
                            return 'Nomor telepon tidak boleh kosong!';
                          }
                          if (!RegExp(r'^[0-9+\-\s()]+$').hasMatch(trimmed)) {
                            return 'Nomor telepon hanya boleh memuat angka dan karakter pemisah (+, -, spasi, tanda kurung).';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // === Domisili / Alamat Kost ===
                      TextFormField(
                        initialValue: _address,
                        maxLines: 3,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'Domisili / Alamat Kost',
                          hintText: 'Contoh: Beji, Depok, Jawa Barat',
                          prefixIcon: Icon(Icons.home_outlined),
                          alignLabelWithHint: true,
                        ),
                        onChanged: (value) => _address = value,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Domisili atau alamat kost tidak boleh kosong!';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // === URL Foto Profil ===
                      TextFormField(
                        initialValue: _profilePictureUrl,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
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
                      const SizedBox(height: 24),

                      // === Tombol Simpan ===
                      FilledButton(
                        onPressed: _submit,
                        child: const Text('Simpan'),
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
