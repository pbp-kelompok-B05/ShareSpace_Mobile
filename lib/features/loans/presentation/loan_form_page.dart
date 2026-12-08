import 'package:flutter/material.dart';
import '../data/loan_service.dart';

class LoanFormPage extends StatefulWidget {
  const LoanFormPage({
    super.key,
    required this.itemId,
    required this.itemName,
    this.initialDates,
    this.initialNotes,
    this.onSave,
  });

  final int itemId;
  final String itemName;
  final DateTimeRange? initialDates;
  final String? initialNotes;
  final Future Function(DateTimeRange dates, String notes)? onSave;

  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _notesController = TextEditingController();
  DateTimeRange? _dates;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dates = widget.initialDates; // Tampilkan nilai yang sudah disimpan di Django
    _notesController.text = widget.initialNotes ?? '';
  }

  @override
  void dispose() {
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

  Future _saveChanges() async {
    final dates = _dates;
    final save = widget.onSave;

    if (_saving || dates == null || save == null) return;

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await save(dates, _notesController.text);

      if (mounted) {
        Navigator.pop(context, 'Pengajuan berhasil diperbarui');
      }
    } on LoanApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 409 || error.statusCode == null) {
        // Status sudah berubah atau hasil request belum pasti.
        // Kembali ke halaman detail untuk mengambil data terbaru.
        Navigator.pop(context, error.message);
      } else {
        // Misalkan tanggal tidak valid. Isian tetap ada untuk diperbaiki.
        setState(() {
          () => _error = error.message;
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates;
    final isEditing = widget.onSave != null;
    
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(isEditing? 'Edit Pengajuan' : 'Ajukan Peminjaman')),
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
            FilledButton(
              onPressed: isEditing && !_saving ? _saveChanges : null, 
              child: Text(isEditing ? 'Simpan perubahan' : 'Kirim pengajuan'),
            ),
            if (_saving) const Text('Menyimpan perubahan...'),
            if (!isEditing) const Text('Pengiriman pengajuan belum tersedia.'),
            if (_error != null) Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          ],
        )
      )
    );
  }
}
