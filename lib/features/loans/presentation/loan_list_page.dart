import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:sharespace_mobile/features/loans/data/loan_request.dart';
import '../data/loan_service.dart';
import 'loan_detail_page.dart';
import 'package:provider/provider.dart';
import '../../../services/auth_state.dart';
import '../../items/data/item.dart';
import 'loan_item_picker_page.dart';
import 'open_loan_form.dart';

String getLoanRoleTitle(LoanRole role) {
  if (role == LoanRole.borrower) return 'Sebagai peminjam.';
  return 'Sebagai pemilik barang.';
}

class LoanListPage extends StatefulWidget {
  const LoanListPage({
    super.key, 
    required this.role, 
    this.client, 
    this.token,
  });

  final LoanRole role;
  final http.Client? client;
  final String? token;

  @override
  State<LoanListPage> createState() => _LoanListPage();
}

class _LoanListPage extends State<LoanListPage> {
  static const statusLabels = {
    '': 'Semua status',
    'pending': 'Menunggu konfirmasi',
    'approved': 'Disetujui',
    'borrowed': 'Sedang dipinjam',
    'completed': 'Selesai',
    'rejected': 'Ditolak',
    'cancelled': 'Dibatalkan',
  };

  int _page = 1;
  String _status = '';
  bool _handlingUnauthorized = false;
  http.Client? _localClient;
  late final LoanService _service;
  late Future<LoanPage> _loans;

  // Saat halaman dibuka, siapkan service dan ambil halaman pertama
  @override
  void initState() {
    super.initState();
    http.Client? client = widget.client;

    if (client == null) { // Buat client sendiri apabila belum tersedia
      client = http.Client();
      _localClient = client;
    }

    _service = LoanService( // Siapkan service dengan token pengguna
      client: client,
      token: widget.token, // BARU
      onUnauthorized: _handleUnauthorized, // BARU
    );

    _loans = _fetchLoans(); // Ambil daftar transaksi
  }

  // Menangani sesi login yang sudah tidak valid
  Future<void> _handleUnauthorized() async {
    if (!mounted || _handlingUnauthorized) return;
    final auth = context.read<AuthState?>();

    // Pastikan respons berasal dari sesi yang masih digunakan.
    if (auth == null || widget.token == null) return;
    if (auth.token != widget.token) return;

    _handlingUnauthorized = true;
    final listRoute = ModalRoute.of(context);
    await auth.logout(); // Bersihkan sesi melalui modul Auth.

    if (!mounted || listRoute == null || !listRoute.isActive) {
      return;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    navigator.popUntil((route) => route == listRoute); // Tutup halaman detail atau form yang sedang terbuka

    if (navigator.canPop()) { // Kembali ke halaman pemilihan peran
      navigator.pop();
    }

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Sesi berakhir. Silakan masuk kembali.'),
      ),
    );
  }

  // Fetch data
  Future<LoanPage> _fetchLoans() async {
    try {
      return await _service.fetchLoans(
        role: widget.role,
        status: _status,
        page: _page,
      );
    } on LoanApiException catch (error) {
      // Halaman terakhir bisa hilang (mis. transaksi dibatalkan): DRF 404.
      if (error.statusCode == 404 && _page > 1) {
        _page = 1;
        return _service.fetchLoans(
          role: widget.role,
          status: _status,
          page: 1,
        );
      }
      rethrow;
    }
  }

  // Ambil ulang data saat filter atau halaman berubah
  void _loadPage(int page, {String? status}) {
    setState(() {
      _page = page;
      if (status != null) _status = status;
      _loans = _fetchLoans();
    });
  }

  // Memilih barang dan membuka form pengajuan.
  Future _requestLoan() async {
    final auth = context.read<AuthState>();
    final username = auth.cachedProfile?.username ?? auth.username;

    if (username == null || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Silakan login terlebih dahulu.'),
        ),
      );
      return;
    }

    // Buka halaman pemilihan barang.
    final item = await Navigator.push<Item>(
      context,
      MaterialPageRoute(
        builder: (context) {
          return LoanItemPickerPage(
            username: username,
          );
        },
      ),
    );

    // Pengguna membatalkan pemilihan barang.
    if (!mounted || item == null) return;

    // Buka form pengajuan.
    await openLoanForm(
      context: context,
      itemId: item.id,
      itemName: item.name,
      service: _service,
      onCreated: () {
        if (mounted) {
          _loadPage(1, status: '');
        }
      },
    );
  }

  Widget _buildRequestButton() {
    return FilledButton.icon(
      onPressed: _requestLoan,
      icon: const Icon(Icons.add),
      label: const Text('Ajukan peminjaman'),
    );
  }

  @override
  void dispose() {
    _localClient?.close();
    super.dispose();
  }

  // Susunan layar
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(getLoanRoleTitle(widget.role))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.role == LoanRole.borrower) ...[
              _buildRequestButton(),
              const SizedBox(height: 16),
            ],
            _buildFilter(),
            const SizedBox(height: 12),
            Expanded(
              child: FutureBuilder<LoanPage>(
                future: _loans, 
                builder: _buildResult,
              )
            )
          ],
        ),
      )
    );
  }

  Widget _buildFilter() {
    return DropdownButton<String>(
      value: _status,
      isExpanded: true,
      items: [
        for (final entry in statusLabels.entries)
          DropdownMenuItem(
            value: entry.key,
            child: Text(entry.value),
          ),
      ],
      onChanged: (status) {
        if (status != null) {
          _loadPage(1, status: status);
        }
      },
    );
  }

  // Tentukan tampilan berdasarkan hasil permintaan ke Django
  Widget _buildResult(BuildContext context, AsyncSnapshot<LoanPage> snapshot) {
    // Permintaan masih berjalan. Tampilkan indikator loading.
    if (snapshot.connectionState != ConnectionState.done) {
      return const Center(child: CircularProgressIndicator());
    }

    // Permintaan sudah selesai, tetapi ada error
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(snapshot.error.toString(), textAlign: TextAlign.center),
            TextButton(
              onPressed: () {
                _loadPage(_page); // Coba ambil ulang halaman yang sama.
              },
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    // Permintaan berhasil
    final loanPage = snapshot.requireData;
    if (loanPage.results.isEmpty) { // Kosong
      String message = 'Belum ada transaksi peminjaman.';
      if (_status.isNotEmpty) {
        final label = statusLabels[_status];
        message = 'Tidak ada transaksi dengan status $label';
      } 

      return Center(
        child: Text(
          message,
          textAlign: TextAlign.center,
        ),
      );
    }    

    // Transaksi ada, tampilkan
    return Column(
      children: [
        Expanded(child: _buildLoanList(loanPage)),
        _buildPageButtons(loanPage),
      ],
    );
  }

  Widget _buildLoanList(LoanPage loanPage) {
    final loans = loanPage.results;

    return ListView.separated(
      itemCount: loans.length,
      separatorBuilder: (context, index) { // Pemisah
        return const Divider(height: 1);
      },
      itemBuilder: (context, index) { // Tampilan satu transaksi
        final loan = loans[index];
        return _buildLoanTile(loan);
      },
    );
  }

  Widget _buildLoanTile(LoanRequest loan) {
    String contact;
    if (widget.role == LoanRole.borrower) {
      contact = 'Pemilik: ${loan.ownerName}';
    } else {
      contact = 'Peminjam: ${loan.borrowerName}';
    }

    return ListTile(
      title: Text(loan.itemName),
      subtitle: Text('$contact\n${loan.statusLabel}'),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) {
              return LoanDetailPage(
                loanId: loan.id, 
                service: _service, 
                onChanged: () => _loadPage(_page)
              );
            }
          )
        );
      },
    );
  }

  Widget _buildPageButtons(LoanPage loanPage) {
    VoidCallback? goToPreviousPage;
    VoidCallback? goToNextPage;

    if (loanPage.previous != null) {
      goToPreviousPage = () {
        _loadPage(_page - 1);
      };
    }

    if (loanPage.next != null) {
      goToNextPage = () {
        _loadPage(_page + 1);
      };
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: 'Halaman sebelumnya',
          onPressed: goToPreviousPage,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('Halaman $_page'),
        IconButton(
          tooltip: 'Halaman berikutnya',
          onPressed: goToNextPage,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
