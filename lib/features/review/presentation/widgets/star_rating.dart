import 'package:flutter/material.dart';

/// Bintang rating 1–5. Jika [onChanged] diisi, bintang dapat diketuk (mode input).
class StarRating extends StatelessWidget {
  const StarRating({
    super.key,
    required this.rating,
    this.onChanged,
    this.size = 18,
  });

  final int rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFFE0A100);
    final stars = List.generate(5, (index) {
      final value = index + 1;
      final icon = Icon(
        value <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
        color: color,
        size: size,
      );
      if (onChanged == null) return icon;
      return IconButton(
        tooltip: '$value bintang',
        visualDensity: VisualDensity.compact,
        onPressed: () => onChanged!(value),
        icon: icon,
      );
    });
    return Semantics(
      label: 'Rating $rating dari 5',
      child: Row(mainAxisSize: MainAxisSize.min, children: stars),
    );
  }
}
