import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/enums.dart';

/// Pastille de disponibilité avec un point de couleur (disponible / sur
/// commande / épuisé).
class AvailabilityBadge extends StatelessWidget {
  final Availability availability;

  const AvailabilityBadge({super.key, required this.availability});

  Color get _color => switch (availability) {
        Availability.disponible => AppColors.success,
        Availability.surCommande => AppColors.warning,
        Availability.epuise => AppColors.danger,
      };

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          availability.label,
          style: TextStyle(
            color: _color,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
