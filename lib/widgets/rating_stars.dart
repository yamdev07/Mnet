import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Affiche une note sur 5 sous forme d'étoiles + valeur numérique.
class RatingStars extends StatelessWidget {
  final double note;
  final double size;

  const RatingStars({super.key, required this.note, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final full = note.floor();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 5; i++)
          Icon(
            i < full ? Icons.star : Icons.star_border,
            size: size,
            color: AppColors.warning,
          ),
        const SizedBox(width: 4),
        Text(
          note.toStringAsFixed(1),
          style: TextStyle(
            fontSize: size * 0.8,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
