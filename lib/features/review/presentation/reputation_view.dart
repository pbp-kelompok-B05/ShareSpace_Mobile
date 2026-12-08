import 'package:flutter/material.dart';

import '../data/review_models.dart';
import 'review_common.dart';
import 'widgets/reputation_card.dart';
import 'widgets/star_rating.dart';

/// Reputasi seorang pengguna beserta ulasan publik yang ia terima.
///
/// Dipakai di tab "Reputasi" (pengguna sendiri) dan halaman cek reputasi pengguna lain.
class ReputationView extends StatefulWidget {
  const ReputationView({
    super.key,
    required this.session,
    required this.username,
    this.header,
  });

  final ReviewSession session;
  final String username;

  /// Widget tambahan di atas kartu reputasi (mis. kolom cari pengguna).
  final Widget? header;

  @override
  State<ReputationView> createState() => _ReputationViewState();
}

class _ReputationViewState extends State<ReputationView> {
  late Future<Reputation> _reputation;
  final _reviews = <ReceivedReview>[];
  int _page = 1;
  bool _hasNext = false;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _reputation = _load();
  }

  /// Memuat reputasi dan halaman pertama ulasan secara paralel.
  Future<Reputation> _load() async {
    final service = widget.session.service;
    final token = widget.session.token;
    final results = await Future.wait([
      service.fetchReputation(widget.username, token: token),
      service.fetchReceivedReviews(widget.username, token: token),
    ]);
    final page = results[1] as Paginated<ReceivedReview>;
    _reviews
      ..clear()
      ..addAll(page.results);
    _page = 1;
    _hasNext = page.hasNext;
    return results[0] as Reputation;
  }

  Future<void> _refresh() async {
    final future = _load();
    setState(() {
      _reputation = future;
    });
    try {
      await future;
    } catch (_) {
      // Galat ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _loadMore() async {
    setState(() => _loadingMore = true);
    try {
      final page = await widget.session.service.fetchReceivedReviews(
        widget.username,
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

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Reputation>(
      future: _reputation,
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
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              ?widget.header,
              ReputationCard(reputation: snapshot.data!),
              const SizedBox(height: 16),
              Text(
                'Ulasan yang diterima',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (_reviews.isEmpty)
                const EmptyState(
                  icon: Icons.rate_review_outlined,
                  message: 'Belum ada ulasan untuk pengguna ini.',
                ),
              for (final review in _reviews)
                _ReceivedReviewTile(review: review),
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

class _ReceivedReviewTile extends StatelessWidget {
  const _ReceivedReviewTile({required this.review});

  final ReceivedReview review;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        child: Text(review.reviewer.characters.first.toUpperCase()),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(review.reviewer, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          StarRating(rating: review.rating, size: 14),
        ],
      ),
      subtitle: Text(
        [
          if (review.comment.isNotEmpty) review.comment,
          formatDate(review.createdAt),
        ].join('\n'),
      ),
    );
  }
}

/// Halaman cek reputasi pengguna lain berdasarkan username.
class UserReputationPage extends StatelessWidget {
  const UserReputationPage({
    super.key,
    required this.session,
    required this.username,
  });

  final ReviewSession session;
  final String username;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Reputasi @$username')),
      body: ReputationView(session: session, username: username),
    );
  }
}

/// Kolom pencarian username untuk membuka [UserReputationPage].
class UserLookupField extends StatefulWidget {
  const UserLookupField({super.key, required this.session});

  final ReviewSession session;

  @override
  State<UserLookupField> createState() => _UserLookupFieldState();
}

class _UserLookupFieldState extends State<UserLookupField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    final username = _controller.text.trim();
    if (username.isEmpty) {
      showReviewMessage(context, 'Masukkan username yang ingin dicek.');
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            UserReputationPage(session: widget.session, username: username),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => _open(),
        decoration: InputDecoration(
          labelText: 'Cek reputasi pengguna lain',
          hintText: 'Username',
          border: const OutlineInputBorder(),
          suffixIcon: IconButton(
            tooltip: 'Cek reputasi',
            onPressed: _open,
            icon: const Icon(Icons.search),
          ),
        ),
      ),
    );
  }
}
