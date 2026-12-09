import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'report_detail_page.dart';
import 'report_form_page.dart';
import 'review_common.dart';
import 'widgets/review_ui.dart';

/// Tab "Laporan": daftar laporan milik pengguna dengan filter status.
class ReportsTab extends StatefulWidget {
  const ReportsTab({super.key, required this.session});

  final ReviewSession session;

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  late Future<void> _future;
  ReportChoices _choices = const ReportChoices(reasons: [], statuses: []);
  String? _status;
  final _reports = <Report>[];
  int _page = 1;
  bool _hasNext = false;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<void> _load() async {
    final service = widget.session.service;
    final token = widget.session.token;
    final results = await Future.wait([
      if (_choices.reasons.isEmpty) service.fetchReportChoices(token: token),
      service.fetchReports(status: _status, token: token),
    ]);
    if (results.length == 2) _choices = results.first as ReportChoices;
    final page = results.last as Paginated<Report>;
    _reports
      ..clear()
      ..addAll(page.results);
    _page = 1;
    _hasNext = page.hasNext;
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _future = future;
    });
    try {
      await future;
    } catch (_) {
      // Ditampilkan oleh FutureBuilder.
    }
  }

  void _filter(String? status) {
    if (status == _status) return;
    _status = status;
    _refresh();
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final page = await widget.session.service.fetchReports(
        status: _status,
        page: _page + 1,
        token: widget.session.token,
      );
      if (!mounted) return;
      setState(() {
        _page += 1;
        _hasNext = page.hasNext;
        _reports.addAll(page.results);
      });
    } catch (error) {
      if (mounted) await showReviewError(context, error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _create() async {
    if (_choices.reasons.isEmpty) {
      showReviewMessage(
        context,
        'Pilihan alasan belum dimuat. Tarik layar untuk memuat ulang.',
      );
      return;
    }
    final created = await Navigator.of(context).push<Report>(
      MaterialPageRoute(
        builder: (_) =>
            ReportFormPage(session: widget.session, choices: _choices),
      ),
    );
    if (created == null || !mounted) return;
    showReviewMessage(
      context,
      'Laporan berhasil dikirim dan akan ditinjau admin.',
    );
    await _refresh();
  }

  Future<void> _open(Report report) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReportDetailPage(
          session: widget.session,
          choices: _choices,
          report: report,
        ),
      ),
    );
    if (changed == true && mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create-report',
        onPressed: _create,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add),
        label: const Text(
          'Buat Laporan',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: FutureBuilder<void>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return ErrorRetry(error: snapshot.error, onRetry: _refresh);
          }
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final option in [
                        const ChoiceOption(value: '', label: 'Semua'),
                        ..._choices.statuses,
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _StatusFilterChip(
                            option: option,
                            selected: (_status ?? '') == option.value,
                            onSelected: () => _filter(
                              option.value.isEmpty ? null : option.value,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_reports.isEmpty)
                  const EmptyState(
                    icon: Icons.flag_outlined,
                    message:
                        'Belum ada laporan. Laporkan masalah transaksi, barang, '
                        'atau pengguna lewat tombol di bawah.',
                  ),
                for (final report in _reports)
                  _ReportCard(report: report, onTap: () => _open(report)),
                if (_hasNext)
                  OutlinedButton(
                    onPressed: _loadingMore ? null : _loadMore,
                    style: reviewOutlinedStyle(context),
                    child: Text(_loadingMore ? 'Memuat…' : 'Muat lebih banyak'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.option,
    required this.selected,
    required this.onSelected,
  });

  final ChoiceOption option;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(option.label),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onSelected(),
      avatar: option.value.isEmpty
          ? null
          : Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: selected
                    ? scheme.onPrimary
                    : reportStatusStyle(option.value).dot,
                shape: BoxShape.circle,
              ),
            ),
      labelStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: selected ? scheme.onPrimary : scheme.onSurface,
      ),
      selectedColor: scheme.primary,
      backgroundColor: scheme.surface,
      side: BorderSide(color: selected ? scheme.primary : scheme.outline),
      shape: const StadiumBorder(),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final Report report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return ReviewPanel(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  report.reasonLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                formatRelative(report.createdAt),
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${report.targetType.label}: ${report.targetLabel}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            report.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: muted, height: 1.4),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              StatusPill.report(report.status, report.statusLabel),
              const Spacer(),
              Text(
                shortId(report.id),
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
