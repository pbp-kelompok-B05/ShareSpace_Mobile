import 'package:flutter/material.dart';

import '../../data/review_models.dart';
import 'review_ui.dart';
import 'star_rating.dart';

/// Kartu profil reputasi: identitas, Trust Score, dan ringkasan angka.
class ReputationCard extends StatelessWidget {
  const ReputationCard({super.key, required this.reputation});

  final Reputation reputation;

  /// Persentase ulasan bintang 4–5, dihitung dari distribusi rating server.
  int? get _positivePercent {
    if (reputation.reviewCount == 0) return null;
    final positive = reputation.distribution
        .where((row) => row.stars >= 4)
        .fold<int>(0, (sum, row) => sum + row.count);
    return (positive * 100 / reputation.reviewCount).round();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final average = reputation.averageRating;
    final positive = _positivePercent;
    return ReviewPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialAvatar(name: reputation.username),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reputation.username,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Anggota komunitas ShareSpace',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: ReviewColors.tile,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: scheme.outline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Eyebrow('Trust Score'),
                      const SizedBox(height: 2),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            reputation.score?.toString() ?? '–',
                            key: const Key('trust-score'),
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (reputation.score != null)
                            Text(
                              '%',
                              style: theme.textTheme.headlineSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.secondary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified_user,
                          size: 15,
                          color: scheme.onSecondary,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            reputation.level.label,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: scheme.onSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Rata-rata',
                  icon: average == null ? null : Icons.star_rounded,
                  value: average == null ? '–' : average.toStringAsFixed(1),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Ulasan',
                  value: '${reputation.reviewCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  label: 'Transaksi selesai',
                  value: '${reputation.completedCount}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatTile(
                  label: 'Ulasan positif',
                  value: positive == null ? '–' : '$positive%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ReviewColors.tile,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: ReviewColors.star, size: 18),
                const SizedBox(width: 4),
              ],
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Kartu "Distribusi rating" dengan bar per bintang.
class RatingDistributionCard extends StatelessWidget {
  const RatingDistributionCard({super.key, required this.reputation});

  final Reputation reputation;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final rows = [...reputation.distribution]
      ..sort((a, b) => b.stars.compareTo(a.stars));
    return ReviewPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Eyebrow('Ringkasan nilai'),
          const SizedBox(height: 2),
          Text(
            'Distribusi rating',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Row(
                      children: [
                        Text('${row.stars}'),
                        const SizedBox(width: 3),
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: ReviewColors.star,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: row.percent / 100,
                        minHeight: 8,
                        color: scheme.primary,
                        backgroundColor: ReviewColors.tile,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${row.count}',
                      textAlign: TextAlign.end,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Kartu ulasan: nama, waktu relatif, bintang, dan komentar dalam tanda kutip.
class CommunityReviewCard extends StatelessWidget {
  const CommunityReviewCard({
    super.key,
    required this.name,
    required this.rating,
    required this.comment,
    required this.time,
    this.subtitle,
    this.trailing,
    this.footer,
  });

  final String name;
  final int rating;
  final String comment;
  final String time;
  final String? subtitle;
  final Widget? trailing;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return ReviewPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                Text(time, style: TextStyle(color: muted, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 8),
          StarRating(rating: rating, size: 18),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('"$comment"', style: TextStyle(color: muted, height: 1.4)),
          ],
          ?footer,
        ],
      ),
    );
  }
}
