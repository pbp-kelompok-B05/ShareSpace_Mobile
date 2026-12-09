import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
import 'review_form_page.dart';
import 'widgets/reputation_card.dart';
import 'widgets/review_ui.dart';

/// Tab "Ulasan": transaksi yang menunggu ulasan dan daftar ulasan milik pengguna.
class ReviewsTab extends StatefulWidget {
  const ReviewsTab({super.key, required this.session});

  final ReviewSession session;

  @override
  State<ReviewsTab> createState() => _ReviewsTabState();
}

class _ReviewsTabState extends State<ReviewsTab> {
  ReviewTab _tab = ReviewTab.written;
  late Future<void> _future;
  List<PendingReview> _pending = const [];
  final _reviews = <MyReview>[];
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
      service.fetchPendingReviews(token: token),
      service.fetchMyReviews(_tab, token: token),
    ]);
    final page = results[1] as Paginated<MyReview>;
    _pending = results[0] as List<PendingReview>;
    _reviews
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

  void _switchTab(ReviewTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    _refresh();
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final page = await widget.session.service.fetchMyReviews(
        _tab,
        page: _page + 1,
        token: widget.session.token,
      );
      if (!mounted) return;
      setState(() {
        _page += 1;
        _hasNext = page.hasNext;
        _reviews.addAll(page.results);
      });
    } catch (error) {
      if (mounted) await showReviewError(context, error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _openForm({PendingReview? pending, MyReview? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewFormPage(
          session: widget.session,
          pending: pending,
          existing: existing,
        ),
      ),
    );
    if (saved != true || !mounted) return;
    showReviewMessage(
      context,
      existing == null
          ? 'Ulasan berhasil dikirim. Terima kasih!'
          : 'Ulasan berhasil diperbarui.',
    );
    if (pending != null) _tab = ReviewTab.written;
    await _refresh();
  }

  Future<void> _delete(MyReview review) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus ulasan?'),
        content: Text(
          'Ulasanmu untuk @${review.reviewee} akan dihapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    // Optimistic update: hapus dari daftar dulu, kembalikan jika server menolak.
    final index = _reviews.indexOf(review);
    setState(() => _reviews.remove(review));
    try {
      await widget.session.service.deleteReview(
        review.id,
        token: widget.session.token,
      );
      if (mounted) showReviewMessage(context, 'Ulasan dihapus.');
      await _refresh();
    } catch (error) {
      if (!mounted) return;
      setState(() => _reviews.insert(index, review));
      await showReviewError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return ErrorRetry(error: snapshot.error, onRetry: _refresh);
        }
        final isWritten = _tab == ReviewTab.written;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (_pending.isNotEmpty) ...[
                const SectionHeading(
                  eyebrow: 'Menunggu ulasanmu',
                  title: 'Transaksi Selesai',
                ),
                for (final pending in _pending)
                  _PendingCard(
                    pending: pending,
                    onReview: () => _openForm(pending: pending),
                  ),
                const SizedBox(height: 8),
              ],
              const SectionHeading(
                eyebrow: 'Riwayat ulasan',
                title: 'Arsip Ulasanmu',
              ),
              PillToggle<ReviewTab>(
                options: [for (final tab in ReviewTab.values) (tab, tab.label)],
                selected: _tab,
                onChanged: _switchTab,
              ),
              const SizedBox(height: 12),
              if (_reviews.isEmpty)
                EmptyState(
                  icon: Icons.reviews_outlined,
                  message: isWritten
                      ? 'Kamu belum menulis ulasan.'
                      : 'Belum ada ulasan untukmu.',
                ),
              for (final review in _reviews)
                CommunityReviewCard(
                  name: review.itemName,
                  subtitle: isWritten
                      ? 'Untuk: @${review.reviewee} • ${formatDate(review.createdAt)}'
                      : 'Dari: @${review.reviewer} • ${formatDate(review.createdAt)}',
                  rating: review.rating,
                  comment: review.comment,
                  time: '',
                  trailing: isWritten && review.canEdit
                      ? PopupMenuButton<String>(
                          tooltip: 'Aksi ulasan',
                          icon: const Icon(Icons.more_vert),
                          onSelected: (value) => value == 'edit'
                              ? _openForm(existing: review)
                              : _delete(review),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'edit', child: Text('Ubah')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Hapus'),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                  footer: review.isHidden
                      ? Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: StatusPill.report(
                            'rejected',
                            'Disembunyikan admin',
                          ),
                        )
                      : null,
                ),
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
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.pending, required this.onReview});

  final PendingReview pending;
  final VoidCallback onReview;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final role = pending.isBorrower ? 'Pemilik' : 'Peminjam';
    return ReviewPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconTile(icon: Icons.inventory_2_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusPill.report('resolved', 'Selesai'),
                        Text(
                          shortId(pending.loanId),
                          style: TextStyle(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      pending.itemName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$role: @${pending.counterpart}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: onReview,
              style: reviewLimeStyle(context),
              icon: const Icon(Icons.star_rounded, size: 18),
              label: const Text('Beri Ulasan'),
            ),
          ),
        ],
      ),
    );
  }
}
