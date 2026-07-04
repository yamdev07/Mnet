import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/post.dart';

/// Carte d'un post du fil d'actualité.
///
/// ⭐ Règle métier du cahier de charge : le LIEU est mis en avant EN TÊTE du
/// post, avant le nom de l'auteur. L'ordre visuel est donc :
///   1. Lieu (gros, avec icône)   2. Auteur   3. Contenu   4. Photos/produit.
class PostCard extends StatelessWidget {
  final Post post;
  final VoidCallback? onTap;

  const PostCard({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. LIEU — mis en avant en premier.
              Row(
                children: [
                  const Icon(Icons.place, color: AppColors.accent, size: 20),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      post.lieuLibelle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.accent,
                      ),
                    ),
                  ),
                  Text(
                    Formatters.shortDate(post.createdAt),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // 2. Auteur — après le lieu.
              Text(
                post.auteurNom,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              // 3. Contenu.
              Text(post.contenu),
              if (post.productId != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(Icons.shopping_basket_outlined,
                        size: 16, color: AppColors.primary),
                    const SizedBox(width: 4),
                    const Text(
                      'Voir le produit associé',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
