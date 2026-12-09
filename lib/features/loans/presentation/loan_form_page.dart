import 'dart:async';

import 'package:flutter/material.dart';

import '../data/loan_service.dart';
import 'loan_recaptcha.dart'
    if (dart.library.js_interop) 'loan_recaptcha_web.dart';
import '../data/loan_request.dart';

class LoanFormPage extends StatefulWidget {
  const LoanFormPage({
    super.key,
    required this.itemId,
    required this.itemName,
    this.initialDates,
    this.initialNotes,
    this.onSave,
    this.service,
    this.onCreated,
  });

  final int itemId;
  final String itemName;
  final DateTimeRange? initialDates;
  final String? initialNotes;
  final Future Function(DateTimeRange dates, String notes)? onSave;
  final LoanService? service;
  final VoidCallback? onCreated;

  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _notesController = TextEditingController();
  DateTimeRange? _dates;
  bool _saving = false;
  String? _error;
  String? _recaptchaToken;
  bool _verifying = false;
  Timer? _recaptchaTimer;

  @override
  void initState() {
    super.initState();
    _dates =
        widget.initialDates; // Tampilkan nilai yang sudah disimpan di Django
    _notesController.text = widget.initialNotes ?? '';
  }

  @override
  void dispose() {
    _recaptchaTimer?.cancel();
    _notesController.dispose();
    super.dispose();
  }

  Future _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final originalStart = widget.initialDates?.start;
    DateTime firstDate = today;
    if (originalStart != null && originalStart.isBefore(today)) {
      firstDate = originalStart;
    }
    final selectedDates = await showDateRangePicker(
      context: context,
      firstDate: firstDate,
      lastDate: DateTime(9999, 12, 31),
      initialDateRange: _dates,
    );

    // Mempertahankan pilihan sebelumnya ketika user menutup kalendar
    if (!mounted || selectedDates == null) return;

    setState(() {
      _dates = selectedDates;
      _error = null;
    });
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  // Validasi form
  String? _validateForm() {
    final dates = _dates;
    final today = DateUtils.dateOnly(DateTime.now());
    final isEditing = widget.onSave != null;

    if (dates == null) {
      return 'Pilih tanggal peminjaman terlebih dahulu.';
    }

    if (dates.start.isBefore(today) &&
        dates.start != widget.initialDates?.start) {
      return 'Tanggal mulai tidak boleh di masa lalu.';
    }

    if (dates.end.isBefore(dates.start)) {
      return 'Tanggal pengembalian tidak boleh sebelum tanggal mulai.';
    }

    if (!isEditing && _recaptchaToken == null) {
      return 'Selesaikan verifikasi reCAPTCHA terlebih dahulu.';
    }

    return null;
  }

  // Mengirim pengajuan baru
  Future _createLoan() async {
    if (_saving || _verifying) return;

    final validationError = _validateForm();

    if (validationError != null) {
      setState(() {
        _error = validationError;
      });
      return;
    }

    final service = widget.service;
    final dates = _dates;
    final token = _recaptchaToken;

    if (service == null) {
      setState(() {
        _error = 'Layanan peminjaman belum tersedia.';
      });
      return;
    }

    if (dates == null || token == null) return;

    setState(() {
      _saving = true;
      _error = null;
      _resetRecaptcha();
    });

    try {
      final LoanRequest loan = await service.createLoan(
        itemId: widget.itemId,
        startDate: dates.start,
        dueDate: dates.end,
        notes: _notesController.text,
        recaptchaToken: token,
      );

      if (!mounted) return;

      Navigator.pop(context, loan);
    } on LoanApiException catch (error) {
      if (!mounted) return;

      if (error.statusCode == 201) {
        widget.onCreated?.call(); 
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));

        Navigator.pop(context);
        return;
      }

      setState(() {
        _error = error.message;
      });
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // Menyimpan perubahan pengajuan
  Future _saveChanges() async {
    if (_saving) return;

    final validationError = _validateForm();
    if (validationError != null) {
      setState(() {
        _error = validationError;
      });
      return;
    }

    final dates = _dates;
    final save = widget.onSave;

    if (dates == null || save == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await save(dates, _notesController.text);
      if (!mounted) return;
      Navigator.pop(context, 'Pengajuan berhasil diperbarui.');
    } on LoanApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 409 || error.statusCode == null) {
        Navigator.pop(context, error.message);
      } else {
        setState(() {
          _error = error.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  // Membuka verifikasi Google reCAPTCHA.
  Future<void> _verifyRecaptcha() async {
    if (_verifying || _saving) return;

    _recaptchaTimer?.cancel();

    setState(() {
      _verifying = true;
      _recaptchaToken = null;
      _error = null;
    });

    try {
      // Buka WebView atau popup sesuai platform.
      final token = await openLoanRecaptcha(context);

      if (!mounted) return;

      // Pengguna membatalkan verifikasi.
      if (token == null || token.isEmpty) {
        return;
      }

      // Simpan token yang berhasil diperoleh.
      setState(() {
        _recaptchaToken = token;
      });

      // Hapus token setelah 110 detik.
      _recaptchaTimer = Timer(const Duration(seconds: 110), _expireRecaptcha);
    } on TimeoutException {
      if (!mounted) return;

      setState(() {
        _error = 'Waktu verifikasi habis. Silakan coba lagi.';
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = 'Verifikasi gagal. Periksa koneksi dan izin popup.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _verifying = false;
        });
      }
    }
  }

  // Menghapus token yang sudah kedaluwarsa.
  void _expireRecaptcha() {
    if (!mounted) return;

    setState(() {
      _recaptchaToken = null;
      _error = 'Verifikasi kedaluwarsa. Silakan verifikasi kembali.';
    });
  }

  // Hapus token setelah digunakan
  void _resetRecaptcha() {
    _recaptchaTimer?.cancel();
    _recaptchaToken = null;
  }

  // Tombol untuk membuat atau mengedit pengajuan
  Widget _buildSubmitButton() {
    final isEditing = widget.onSave != null;
    VoidCallback? onPressed;
    String buttonText;

    if (isEditing) {
      buttonText = 'Simpan perubahan';
      if (!_saving) onPressed = _saveChanges;
    } else {
      buttonText = 'Kirim pengajuan';
      if (!_saving &&
          !_verifying &&
          _dates != null &&
          _recaptchaToken != null) {
        onPressed = _createLoan;
      }
    }

    return FilledButton(onPressed: onPressed, child: Text(buttonText));
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates;
    final isEditing = widget.onSave != null;

    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEditing ? 'Edit Pengajuan' : 'Ajukan Peminjaman'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              widget.itemName,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _saving ? null : _pickDates,
              icon: const Icon(Icons.calendar_month),
              label: Text(dates == null ? 'Pilih tanggal' : 'Ubah tanggal'),
            ),
            if (dates != null) ...[
              const SizedBox(height: 8),
              Text('Tanggal mulai: ${_formatDate(dates.start)}'),
              Text('Tanggal pengembalian: ${_formatDate(dates.end)}'),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _notesController,
              enabled: !_saving,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan (opsional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (!isEditing && !_saving)
              _buildRecaptcha(), // Hanya jika membuat pengajuan baru
            const SizedBox(height: 16),
            _buildSubmitButton(),
            if (_saving) ...[
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              Text(
                isEditing ? 'Menyimpan perubahan...' : 'Mengirim pengajuan...',
                textAlign: TextAlign.center,
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Tampilan tombol dan status reCAPTCHA.
  Widget _buildRecaptcha() {
    if (_verifying) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_recaptchaToken != null) {
      return const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green),
          SizedBox(width: 8),
          Text('Verifikasi berhasil'),
        ],
      );
    }

    return OutlinedButton.icon(
      onPressed: _saving ? null : _verifyRecaptcha,
      icon: const Icon(Icons.verified_user_outlined),
      label: const Text('Verifikasi reCAPTCHA'),
    );
  }
}
