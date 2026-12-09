import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../data/loan_request.dart';
import '../data/loan_service.dart';
import 'loan_form_page.dart';
import '../../../services/auth_state.dart';
import '../data/loan_schedule.dart';
import '../../review/data/review_models.dart';
import '../../review/data/review_service.dart';
import '../../review/presentation/review_common.dart';
import '../../review/presentation/review_form_page.dart';
import 'loan_report_dialog.dart';
import '../../../screens/cod_schedule_screen.dart';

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
  bool _reviewed = false;
  bool _reported = false;
  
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

  // Menampilkan pesan kepada pengguna.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message)),
      );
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

  // Tombol integrasi antarmodul.
  Widget _buildRelatedActions(LoanRequest loan) {
    final canViewSchedule = loan.status == 'pending' ||
        loan.status == 'approved' ||
        loan.status == 'borrowed' ||
        loan.status == 'completed';

    final canReview = loan.status == 'completed' && !_reviewed;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Divider(),
        const SizedBox(height: 12),

        if (_actionInProgress)
          const LinearProgressIndicator(),

        // Modul 4: Jadwal COD.
        if (canViewSchedule)
          OutlinedButton.icon(
            onPressed: _actionInProgress
                ? null
                : () => _showSchedules(loan),
            icon: const Icon(Icons.calendar_month),
            label: const Text('Lihat jadwal COD'),
          ),

        // Modul 5: Ulasan.
        if (canReview)
          FilledButton.icon(
            onPressed: _actionInProgress
                ? null
                : () => _openReview(loan),
            icon: const Icon(Icons.star_outline),
            label: const Text('Beri ulasan'),
          ),

        // Modul 5: Laporan.
        if (!_reported)
          TextButton.icon(
            onPressed: _actionInProgress
                ? null
                : () => _openReport(loan),
            icon: const Icon(Icons.flag_outlined),
            label: const Text('Laporkan transaksi'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
          ),
      ],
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
        _buildRelatedActions(loan),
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

  // Mengambil jadwal beserta nama dan alamat lokasi.
  Future<List<String>> _fetchSchedules(LoanRequest loan) async {
    final schedules = await widget.service.fetchLoanSchedules(
      loan.id,
    );

    final results = <String>[];
    for (final LoanSchedule schedule in schedules) {
      String title;

      if (schedule.scheduleType == 'pickup') {
        title = 'Pengambilan barang';
      } else {
        title = 'Pengembalian barang';
      }

      final time = schedule.scheduledTime.toLocal();
      final date = _formatDate(time);
      final hour = time.hour.toString().padLeft(2, '0');
      final minute = time.minute.toString().padLeft(2, '0');

      String location;

      try {
        location = await widget.service.fetchCodLocation(
          schedule.locationId,
        );
      } on LoanApiException catch (error) {
        if (error.statusCode == 401) rethrow;

        location = 'Informasi lokasi tidak tersedia.';
      }

      String information = '$title\n$date, $hour:$minute\n$location';
      if (schedule.notes.isNotEmpty) {
        information += '\nCatatan: ${schedule.notes}';
      }

      results.add(information);
    }

    return results;
  }

  // Menampilkan jadwal COD.
  Future _showSchedules(LoanRequest loan) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) {
          return CodScheduleScreen(
            loanId: loan.id,
            token: widget.service.token,
            itemTitle: loan.itemName,
            transactionCode: loan.id,
            borrowerName: loan.borrowerName,
            ownerName: loan.ownerName,
            statusLabel: loan.statusLabel,
            startDateText: _formatDate(loan.startDate),
            endDateText: _formatDate(loan.dueDate),
          );
        },
      ),
    );

    if (!mounted || changed != true) return;

    _retry();
  }

  // Membuka formulir ulasan dari Modul review
  Future _openReview(LoanRequest loan) async {
    if (_actionInProgress || _reviewed) return;

    final auth = context.read<AuthState>();
    final token = auth.token;
    final username = auth.username;

    if (token == null || username == null) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    setState(() {
      _actionInProgress = true;
    });

    try {
      final service = widget.service.reviewService;

      // Ambil transaksi yang masih dapat diulas.
      final pendingReviews = await service.fetchPendingReviews(
        token: token,
      );

      if (!mounted) return;

      PendingReview? selectedReview;

      for (final review in pendingReviews) {
        if (review.loanId == loan.id) {
          selectedReview = review;
          break;
        }
      }

      if (selectedReview == null) {
        setState(() {
          _reviewed = true;
        });

        _showMessage('Transaksi ini tidak tersedia untuk diulas.');
        return;
      }

      final session = ReviewSession(
        service: service,
        token: token,
        username: username,
      );

      // Buka halaman ulasan milik Modul 5.
      final success = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) {
            return ReviewFormPage(
              session: session,
              pending: selectedReview,
            );
          },
        ),
      );

      if (!mounted || success != true) return;

      setState(() {
        _reviewed = true;
      });

      _showMessage('Ulasan berhasil dikirim.');
    } on ReviewApiException catch (error) {
      if (!mounted) return;

      if (error.isUnauthorized) {
        widget.service.onUnauthorized?.call();
      }

      _showMessage(error.message);
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal membuka halaman ulasan.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _actionInProgress = false;
        });
      }
    }
  }

  // Membuka formulir laporan transaksi.
  Future _openReport(LoanRequest loan) async {
    if (_actionInProgress || _reported) return;

    final token = widget.service.token;

    if (token == null || token.isEmpty) {
      _showMessage('Silakan login terlebih dahulu.');
      return;
    }

    setState(() {
      _actionInProgress = true;
    });

    try {
      final service = widget.service.reviewService;

      // Ambil pilihan alasan laporan dari Django.
      final choices = await service.fetchReportChoices(
        token: token,
      );

      if (!mounted) return;

      final success = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return LoanReportDialog(
            loanId: loan.id,
            itemName: loan.itemName,
            token: token,
            service: service,
            choices: choices,
            onUnauthorized: widget.service.onUnauthorized,
          );
        },
      );

      if (!mounted || success != true) return;

      setState(() {
        _reported = true;
      });

      _showMessage('Laporan berhasil dikirim.');
    } on ReviewApiException catch (error) {
      if (!mounted) return;

      if (error.isUnauthorized) {
        widget.service.onUnauthorized?.call();
      }

      _showMessage(error.message);
    } catch (error) {
      if (mounted) {
        _showMessage('Gagal membuka formulir laporan.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _actionInProgress = false;
        });
      }
    }
  }
}
