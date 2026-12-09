import 'package:flutter/material.dart';
import '../data/loan_request.dart';
import '../data/loan_service.dart';
import 'loan_detail_page.dart';
import 'loan_form_page.dart';

Future openLoanForm({
  required BuildContext context,
  required int itemId,
  required String itemName,
  required LoanService service,
  VoidCallback? onCreated,
}) async {
  // Buka form pengajuan.
  final loan = await Navigator.push<LoanRequest>(
    context,
    MaterialPageRoute(
      builder: (context) {
        return LoanFormPage(
          itemId: itemId,
          itemName: itemName,
          service: service,
          onCreated: onCreated,
        );
      },
    ),
  );

  if (!context.mounted || loan == null) return;

  onCreated?.call();

  // Tampilkan pesan keberhasilan.
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text('Pengajuan peminjaman berhasil dikirim.')),
  );

  // Buka detail transaksi yang baru dibuat.
  await Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (context) {
        return LoanDetailPage(loanId: loan.id, service: service, onChanged: onCreated);
      },
    ),
  );
}
