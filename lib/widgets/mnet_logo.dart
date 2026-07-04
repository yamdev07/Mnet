import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Logo de marque réutilisable : tuile verte + mot-clé « Mnet ».
/// Utilisé dans le header d'accueil, le splash et la connexion pour une
/// identité visuelle cohérente.
class MnetLogo extends StatelessWidget {
  final double tileSize;
  final bool showWordmark;
  final Widget? subtitle;

  const MnetLogo({
    super.key,
    this.tileSize = 38,
    this.showWordmark = true,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: tileSize,
          height: tileSize,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primary, AppColors.primaryDark],
            ),
            borderRadius: BorderRadius.circular(tileSize * 0.32),
          ),
          child: Icon(Icons.agriculture,
              color: Colors.white, size: tileSize * 0.56),
        ),
        if (showWordmark) ...[
          const SizedBox(width: 10),
          Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Mnet',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                  height: 1.1,
                ),
              ),
              if (subtitle != null) subtitle!,
            ],
          ),
        ],
      ],
    );
  }
}
