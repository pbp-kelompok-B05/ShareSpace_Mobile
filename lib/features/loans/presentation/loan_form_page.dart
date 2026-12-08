import 'package:flutter/material.dart';

class LoanFormPage extends StatefulWidget {
  const LoanFormPage({
    super.key,
    required this.itemId,
    required this.itemName,
  });

  final int itemId;
  final String itemName;

  @override
  State<LoanFormPage> createState() => _LoanFormPageState();
}

class _LoanFormPageState extends State<LoanFormPage> {
  final _notesController = TextEditingController();
  DateTimeRange? _dates;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future _pickDates() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selectedDates = await showDateRangePicker(
      context: context, 
      firstDate: today, 
      lastDate: DateTime(9999, 12, 31),
      initialDateRange: _dates,
    );

    // Mempertahankan pilihan sebelumnya ketika user menutup kalendar
    if (!mounted || selectedDates == null) return;

    setState(() {
      _dates = selectedDates;
    });
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final dates = _dates;
    
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan peminjaman')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.itemName,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickDates, 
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
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              border: OutlineInputBorder(),
            ),
          )
        ],
      )
    );
  }
}
