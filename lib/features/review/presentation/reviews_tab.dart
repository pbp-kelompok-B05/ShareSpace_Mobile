import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
import 'review_form_page.dart';
import 'widgets/star_rating.dart';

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
        final theme = Theme.of(context);
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (_pending.isNotEmpty) ...[
                Text('Menunggu ulasanmu', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final pending in _pending)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.hourglass_bottom),
                      title: Text(pending.itemName),
                      subtitle: Text(
                        '${pending.isBorrower ? 'Pemilik' : 'Peminjam'}: @${pending.counterpart}',
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () => _openForm(pending: pending),
                        child: const Text('Beri ulasan'),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
              SegmentedButton<ReviewTab>(
                segments: [
                  for (final tab in ReviewTab.values)
                    ButtonSegment(value: tab, label: Text(tab.label)),
                ],
                selected: {_tab},
                onSelectionChanged: (selection) => _switchTab(selection.first),
              ),
              const SizedBox(height: 8),
              if (_reviews.isEmpty)
                EmptyState(
                  icon: Icons.reviews_outlined,
                  message: _tab == ReviewTab.written
                      ? 'Kamu belum menulis ulasan.'
                      : 'Belum ada ulasan untukmu.',
                ),
              for (final review in _reviews)
                _MyReviewCard(
                  review: review,
                  isWritten: _tab == ReviewTab.written,
                  onEdit: () => _openForm(existing: review),
                  onDelete: () => _delete(review),
                ),
              if (_hasNext)
                Center(
                  child: TextButton(
                    onPressed: _loadingMore ? null : _loadMore,
                    child: Text(_loadingMore ? 'Memuat…' : 'Muat lebih banyak'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _MyReviewCard extends StatelessWidget {
  const _MyReviewCard({
    required this.review,
    required this.isWritten,
    required this.onEdit,
    required this.onDelete,
  });

  final MyReview review;
  final bool isWritten;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final who = isWritten
        ? 'Untuk @${review.reviewee}'
        : 'Dari @${review.reviewer}';
    return Card(
      child: ListTile(
        title: Text(review.itemName),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$who · ${formatDate(review.createdAt)}'),
            StarRating(rating: review.rating, size: 16),
            if (review.comment.isNotEmpty) Text(review.comment),
            if (review.isHidden)
              Text(
                'Disembunyikan admin',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
        isThreeLine: true,
        trailing: isWritten && review.canEdit
            ? PopupMenuButton<String>(
                tooltip: 'Aksi ulasan',
                onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Ubah')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              )
            : null,
      ),
    );
  }
}
