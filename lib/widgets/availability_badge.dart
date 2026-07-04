import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../models/enums.dart';

/// Pastille de disponibilité (disponible / sur commande / épuisé).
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        availability.label,
        style: TextStyle(
          color: _color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
