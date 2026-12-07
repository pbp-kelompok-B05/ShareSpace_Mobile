import 'package:flutter/material.dart';
import '../data/loan_request.dart';
import '../data/loan_service.dart';

class LoanDetailPage extends StatefulWidget {
  const LoanDetailPage({super.key, required this.loanId, required this.service});

  final String loanId;
  final LoanService service;

  @override
  State<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState() extends State<LoanDetailPage> {
  late Future<LoanRequest> _loan;
  
  @override
  void initState() {
    super.initState();
    _loan = widget.service.fetchLoanDetail(widget.loanId);
  }

  void _retry() {
    setState(() {
      _loan = widget.service.fetchLoanDetail(widget.loanId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Peminjaman')),
      body: FutureBuilder<LoanRequest>(future: _loan, builder: _buildResult)
    );
  }

  Widget _buildResult(BuildContext context, AsyncSnapshot<LoanRequest> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }

    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(snapshot.error.toString(), textAlign: TextAlign.center),
            TextButton(
              onPressed: _retry,
              child: const Text('Coba lagi'),
            )
          ],
        ),
      );
    }

    return _buildDetail(snapshot.requireData);
  }

  Widget _buildDetail(LoanRequest loan) {
    final contactUrl = loan.contactUrl;
    final returnDate = loan.returnRequestedAt;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (loan.imageUrl.isNotEmpty)
          Image.network(
            loan.imageUrl,
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return const Icon(Icons.image_not_supported_outlined, size: 48);
            },
          ),
        Text(loan.itemName, style: Theme.of(context).textTheme.headlineSmall,),
        _buildInfo('ID transaksi', loan.id),
        _buildInfo('Status', loan.statusLabel),
        _buildInfo('Peminjam', loan.borrowerName),
        _buildInfo('Pemilik', loan.ownerName),
        _buildInfo('Tanggal mulai', _formatDate(loan.startDate)),
        _buildInfo('Tanggal pengembalian', _formatDate(loan.dueDate)),
        _buildInfo('Catatan', loan.notes.isEmpty ? 'Tidak ada catatan.' : loan.notes),
        if (returnDate != null) _buildInfo('Pengembalian diajukan pada', _formatDate(returnDate.toLocal())),
        if (contactUrl != null) _buildInfo('Kontak', _contactText(contactUrl)),
      ],
    );
  }

  // Satu baris informasi
  Widget _buildInfo(String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      subtitle: SelectableText(value),
    );
  }

  // Format tangggal
  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  // Django mengirim dalam bentuk 'tel:' atau 'mailto:'
  String _contactText(String contactUrl) {
    final uri = Uri.tryParse(contactUrl);
    if (uri != null && (uri.scheme == 'tel' || uri.scheme == 'mailto')) return uri.path;
    return contactUrl;
  }
}
