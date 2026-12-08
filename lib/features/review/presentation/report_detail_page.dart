import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'report_form_page.dart';
import 'review_common.dart';

Color reportStatusColor(BuildContext context, String status) {
  final scheme = Theme.of(context).colorScheme;
  return switch (status) {
    'pending' => Colors.orange.shade800,
    'reviewing' => Colors.blue.shade700,
    'resolved' => scheme.primary,
    _ => scheme.error,
  };
}

class ReportStatusChip extends StatelessWidget {
  const ReportStatusChip({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) {
    final color = reportStatusColor(context, report.status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        report.statusLabel,
        style: TextStyle(color: color, fontSize: 12),
      ),
    );
  }
}

/// Detail satu laporan. Mengembalikan `true` jika laporan berubah atau dibatalkan.
class ReportDetailPage extends StatefulWidget {
  const ReportDetailPage({
    super.key,
    required this.session,
    required this.choices,
    required this.report,
  });

  final ReviewSession session;
  final ReportChoices choices;
  final Report report;

  @override
  State<ReportDetailPage> createState() => _ReportDetailPageState();
}

class _ReportDetailPageState extends State<ReportDetailPage> {
  late Report _report = widget.report;
  bool _changed = false;
  bool _busy = false;

  Future<void> _edit() async {
    final updated = await Navigator.of(context).push<Report>(
      MaterialPageRoute(
        builder: (_) => ReportFormPage(
          session: widget.session,
          choices: widget.choices,
          existing: _report,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    setState(() {
      _report = updated;
      _changed = true;
    });
    showReviewMessage(context, 'Laporan berhasil diperbarui.');
  }

  Future<void> _cancel() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Batalkan laporan?'),
        content: const Text(
          'Laporan yang dibatalkan akan dihapus dan tidak ditinjau admin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kembali'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Batalkan laporan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.session.service.deleteReport(
        _report.id,
        token: widget.session.token,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) await showReviewError(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _report;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Laporan')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    report.reasonLabel,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                ReportStatusChip(report: report),
              ],
            ),
            const SizedBox(height: 8),
            Text('${report.targetType.label}: ${report.targetLabel}'),
            Text(
              'Dikirim ${formatDate(report.createdAt)}',
              style: theme.textTheme.bodySmall,
            ),
            const Divider(height: 24),
            Text(report.description),
            if (report.adminNote.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined),
                  title: const Text('Tanggapan admin'),
                  subtitle: Text(report.adminNote),
                ),
              ),
            ],
            const SizedBox(height: 24),
            if (report.canEdit)
              Wrap(
                spacing: 12,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    onPressed: _busy ? null : _edit,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Ubah'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _cancel,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Batalkan laporan'),
                  ),
                ],
              )
            else
              Text(
                'Laporan yang sudah ditinjau admin tidak dapat diubah.',
                style: theme.textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
