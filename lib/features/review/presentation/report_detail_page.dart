import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'report_form_page.dart';
import 'review_common.dart';
import 'widgets/review_ui.dart';

/// Pill status laporan (dipakai di daftar dan detail).
class ReportStatusChip extends StatelessWidget {
  const ReportStatusChip({super.key, required this.report});

  final Report report;

  @override
  Widget build(BuildContext context) =>
      StatusPill.report(report.status, report.statusLabel);
}

/// Tanggal dan jam, mis. "4 Okt 2026, 14:20".
String _formatDateTime(DateTime? value) {
  if (value == null) return '';
  final local = value.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${formatDate(local)}, $hh:$mm';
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
            child: const Text('Ya, batalkan'),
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
    final muted = theme.colorScheme.onSurfaceVariant;
    final report = _report;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Detail Laporan')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Row(
              children: [
                ReportStatusChip(report: report),
                const Spacer(),
                Text(
                  'ID Laporan: ${shortId(report.id)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ReviewPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _DetailSection(
                    label: 'Target',
                    value: '${report.targetType.label}: ${report.targetLabel}',
                  ),
                  _DetailSection(label: 'Alasan', value: report.reasonLabel),
                  _DetailSection(
                    label: 'Deskripsi',
                    value: report.description,
                    plain: true,
                  ),
                  _DetailSection(
                    label: 'Dibuat pada',
                    value: _formatDateTime(report.createdAt),
                    plain: true,
                    last: report.adminNote.isEmpty,
                  ),
                  if (report.adminNote.isNotEmpty)
                    _DetailSection(
                      label: 'Tanggapan admin',
                      value: report.adminNote,
                      plain: true,
                      last: true,
                    ),
                ],
              ),
            ),
            _InfoNote(
              text: report.canEdit
                  ? 'Laporan hanya bisa diubah selama status Menunggu.'
                  : 'Laporan yang sudah ditinjau admin tidak dapat diubah.',
            ),
            if (report.canEdit) ...[
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: _busy ? null : _edit,
                style: reviewOutlinedStyle(context),
                child: const Text('Ubah Laporan'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _busy ? null : _cancel,
                style: reviewOutlinedStyle(
                  context,
                  color: ReviewColors.rejectedFg,
                ),
                child: const Text('Batalkan Laporan'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({
    required this.label,
    required this.value,
    this.plain = false,
    this.last = false,
  });

  final String label;
  final String value;
  final bool plain;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Eyebrow(label),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: plain ? 14 : 15,
            height: 1.4,
            fontWeight: plain ? FontWeight.w400 : FontWeight.w700,
          ),
        ),
        if (!last) ...[
          const SizedBox(height: 12),
          Divider(height: 1, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReviewColors.pendingBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            size: 18,
            color: ReviewColors.pendingFg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: ReviewColors.pendingFg,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
