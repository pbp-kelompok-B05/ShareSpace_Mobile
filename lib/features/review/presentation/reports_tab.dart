import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'report_detail_page.dart';
import 'report_form_page.dart';
import 'review_common.dart';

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
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'create-report',
        onPressed: _create,
        icon: const Icon(Icons.flag_outlined),
        label: const Text('Buat laporan'),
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
                          child: ChoiceChip(
                            label: Text(option.label),
                            selected: (_status ?? '') == option.value,
                            onSelected: (_) => _filter(
                              option.value.isEmpty ? null : option.value,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_reports.isEmpty)
                  const EmptyState(
                    icon: Icons.flag_outlined,
                    message:
                        'Belum ada laporan. Laporkan masalah transaksi, barang, '
                        'atau pengguna lewat tombol di bawah.',
                  ),
                for (final report in _reports)
                  Card(
                    child: ListTile(
                      onTap: () => _open(report),
                      title: Text(report.reasonLabel),
                      subtitle: Text(
                        '${report.targetType.label}: ${report.targetLabel}\n'
                        '${formatDate(report.createdAt)}',
                      ),
                      isThreeLine: true,
                      trailing: ReportStatusChip(report: report),
                    ),
                  ),
                if (_hasNext)
                  Center(
                    child: TextButton(
                      onPressed: _loadingMore ? null : _loadMore,
                      child: Text(
                        _loadingMore ? 'Memuat…' : 'Muat lebih banyak',
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
