import 'package:flutter/material.dart';

import '../../data/review_models.dart';
import 'star_rating.dart';

/// Ringkasan Trust Score, rata-rata rating, dan distribusi bintang.
class ReputationCard extends StatelessWidget {
  const ReputationCard({super.key, required this.reputation});

  final Reputation reputation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final average = reputation.averageRating;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primary,
                  child: Text(
                    reputation.score?.toString() ?? '–',
                    key: const Key('trust-score'),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Trust Score', style: theme.textTheme.labelMedium),
                      Text(
                        reputation.level.label,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${reputation.completedCount} transaksi selesai',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Text(
                  average == null
                      ? 'Belum ada rating'
                      : average.toStringAsFixed(1),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(width: 8),
                StarRating(rating: (average ?? 0).round()),
                const Spacer(),
                Text(
                  '${reputation.reviewCount} ulasan',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            if (reputation.reviewCount > 0) ...[
              const SizedBox(height: 8),
              for (final row in reputation.distribution)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      SizedBox(width: 24, child: Text('${row.stars}★')),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: row.percent / 100,
                            minHeight: 8,
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text('${row.count}', textAlign: TextAlign.end),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
