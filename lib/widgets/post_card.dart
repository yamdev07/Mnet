import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/utils/formatters.dart';
import '../models/enums.dart';
import '../models/post.dart';
import '../models/product.dart';
import 'culture_visual.dart';

/// Carte d'un post du fil d'actualité.
///
/// ⭐ Règle métier du cahier de charge : le LIEU est mis en avant EN TÊTE du
/// post, avant le nom de l'auteur. Ordre visuel : lieu → auteur → contenu.
/// Quand [product] est fourni, l'offre citée est affichée en aperçu cliquable
/// (vignette, titre, prix) plutôt qu'un simple lien générique.
class PostCard extends StatelessWidget {
  final Post post;
  final Product? product;
  final VoidCallback? onTap;

  const PostCard({super.key, required this.post, this.product, this.onTap});

  /// Couleur d'avatar dérivée du nom : chaque auteur garde la sienne.
  static const List<List<Color>> _avatarTints = [
    [Color(0xFF16A34A), Color(0xFF15803D)],
    [Color(0xFFF59E0B), Color(0xFFD97706)],
    [Color(0xFF2563EB), Color(0xFF1D4ED8)],
    [Color(0xFF9333EA), Color(0xFF7E22CE)],
    [Color(0xFF0D9488), Color(0xFF0F766E)],
    [Color(0xFFDB2777), Color(0xFFBE185D)],
  ];

  List<Color> get _tint =>
      _avatarTints[post.auteurNom.codeUnits.fold(0, (a, b) => a + b) %
          _avatarTints.length];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. LIEU — bandeau mis en avant en premier.
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.vertical(
                        top: Radius.circular(21)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.place,
                          color: AppColors.accent, size: 17),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          post.lieuLibelle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                      Text(
                        Formatters.relativeTime(post.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB45309),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 2. Auteur — après le lieu.
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: _tint,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _initials(post.auteurNom),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              post.auteurNom,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // 3. Contenu.
                      Text(
                        post.contenu,
                        style: const TextStyle(
                          color: Color(0xFF374151),
                          height: 1.45,
                          fontSize: 15,
                        ),
                      ),
                      if (product != null) ...[
                        const SizedBox(height: 14),
                        _ProductPreview(product: product!),
                      ] else if (post.productId != null) ...[
                        const SizedBox(height: 14),
                        const _GenericProductLink(),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}

/// Aperçu de l'offre citée par le post.
class _ProductPreview extends StatelessWidget {
  final Product product;
  const _ProductPreview({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FDF8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD9F2E3)),
      ),
      child: Row(
        children: [
          CultureVisual(
            culture: product.typeCulture,
            size: 44,
            borderRadius: BorderRadius.circular(12),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.titre,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  Formatters.pricePerUnit(product.prix, product.unite.label),
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios,
              size: 14, color: AppColors.primary),
        ],
      ),
    );
  }
}

/// Repli quand l'offre citée n'a pas pu être chargée.
class _GenericProductLink extends StatelessWidget {
  const _GenericProductLink();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shopping_basket_outlined,
              size: 16, color: AppColors.primaryDark),
          SizedBox(width: 6),
          Text(
            'Voir le produit associé',
            style: TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
