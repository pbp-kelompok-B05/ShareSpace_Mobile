import 'package:flutter/material.dart';
import '../data/loan_request.dart';
import '../data/loan_service.dart';
import 'loan_form_page.dart';

class LoanDetailPage extends StatefulWidget {
  const LoanDetailPage({super.key, required this.loanId, required this.service, this.onChanged});

  final String loanId;
  final LoanService service;
  final VoidCallback? onChanged;

  @override
  State<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState() extends State<LoanDetailPage> {
  late Future<LoanRequest> _loan;
  bool _actionInProgress = false;
  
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

  // Muat ulang detail, perbarui daftar, lalu tampilkan pesan
  void _refreshTransaction(String message) {
    _retry();
    widget.onChanged?.call();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Buka form dengan tanggal dan catatan transaksi sekarang
  Future _editLoan(LoanRequest loan) async {
    final message = await Navigator.of(context).push(
      MaterialPageRoute<String>(
        builder: (_) => LoanFormPage(
          itemId: loan.itemId,
          itemName: loan.itemName,
          initialDates: DateTimeRange(
            start: loan.startDate,
            end: loan.dueDate,
          ),
          initialNotes: loan.notes,
          onSave: (dates, notes) {
            return widget.service.updateLoan(
              loanId: loan.id,
              startDate: dates.start,
              dueDate: dates.end,
              notes: notes,
            );
          },
        ),
      ),
    );

    // Jika pengguna hanya menekan Kembali, message bernilai null.
    if (mounted && message != null) {
      _refreshTransaction(message);
    }
  }

  Future _confirmAction(LoanRequest loan, LoanAction action) async {
    final answer = await showDialog(
      context: context, 
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('${action.buttonText}?'),
          content: Text('${loan.itemName}\n\n${action.confirmationText}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false), 
              child: const Text('Kembali'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true), 
              child: Text(action.buttonText),
            ),
          ],
        );
      }
    );

    return answer == true;
  }

  Future _runAction(LoanRequest loan, LoanAction action) async {
    if (_actionInProgress) return;

    setState(() {
      _actionInProgress = true;
    });

    try {
      final confirmed = await _confirmAction(loan, action); // Tunggu keputusan pengguna.
      if (!mounted || !confirmed) return;
      await widget.service.performAction(loan.id, action); // Kirim tindakan yang dipilih ke Django.
      if (mounted) {
        _refreshTransaction(action.successText);
      }
    } on LoanApiException catch (error) {
      if (mounted) {
        _refreshTransaction(error.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _actionInProgress = false;
        });
      }
    }
  }

  Widget _buildActionButton(LoanRequest loan, LoanAction action) {
    return OutlinedButton(
      onPressed: _actionInProgress ? null : () {
        _runAction(loan, action);
      } ,
      child: Text(action.buttonText),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_actionInProgress,
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Peminjaman')),
        body: FutureBuilder(
          future: _loan,
          builder: _buildResult,
        ),
      ),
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
        if (loan.availableActions.contains('edit'))
          OutlinedButton(
            onPressed: _actionInProgress ? null : () => _editLoan(loan),
            child: const Text('Edit pengajuan'),
          ),
        for (final action in LoanAction.values) // Tampilkan tindakan yang diizinkan Django untuk user ini
          if (loan.availableActions.contains(action.apiName))
            _buildActionButton(loan, action),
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
