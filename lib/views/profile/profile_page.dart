import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/login_prompt.dart';
import '../../widgets/rating_stars.dart';
import '../seller/seller_products_page.dart';
import 'edit_profile_page.dart';

/// Profil de l'utilisateur. Réservé aux comptes connectés : un visiteur
/// se voit proposer (sans obligation) de se connecter ou créer un compte.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<User?>(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Profil'),
            actions: [
              if (user != null) ...[
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Modifier le profil',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => EditProfilePage(user: user)),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.logout),
                  tooltip: 'Se déconnecter',
                  onPressed: AuthService.instance.logout,
                ),
              ],
            ],
          ),
          body: user == null
              ? const LoginPrompt(
                  message:
                      'Connectez-vous pour gérer votre profil, vos commandes '
                      'et vos produits.',
                )
              : ContentWidth(child: _ProfileBody(user: user)),
        );
      },
    );
  }
}

class _ProfileBody extends StatelessWidget {
  final User user;
  const _ProfileBody({required this.user});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        _Header(user: user),
        const SizedBox(height: 16),
        _InfoCard(
          children: [
            _tile(Icons.phone_outlined, 'Téléphone', user.telephone),
            if (user.adresseTexte != null)
              _tile(Icons.place_outlined, 'Localisation', user.adresseTexte!),
            if (user.saisonnalite != null)
              _tile(Icons.calendar_today_outlined, 'Saisonnalité',
                  user.saisonnalite!),
          ],
        ),
        if (user.isProducteur) ...[
          if (user.cultures.isNotEmpty) ...[
            const SizedBox(height: 22),
            const Text(
              'Ce que je vends',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  letterSpacing: -0.2),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: user.cultures
                  .map((c) => Container(
                        padding: const EdgeInsets.fromLTRB(10, 7, 14, 7),
                        decoration: BoxDecoration(
                          color: CultureVisual.tintFor(c),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FaIcon(CultureVisual.iconFor(c),
                                size: 14, color: CultureVisual.colorFor(c)),
                            const SizedBox(width: 7),
                            Text(
                              c,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: CultureVisual.colorFor(c),
                              ),
                            ),
                          ],
                        ),
                      ))
                  .toList(),
            ),
          ],
          const SizedBox(height: 22),
          Material(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SellerProductsPage()),
              ),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.storefront,
                          color: AppColors.primaryDark),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Espace vendeur',
                              style: TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                          SizedBox(height: 2),
                          Text(
                            'Catalogue, stock et commandes à traiter',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right,
                        color: AppColors.textFaint),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _tile(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 19, color: AppColors.textSecondary),
            const SizedBox(width: 14),
            Text(label,
                style: const TextStyle(color: AppColors.textSecondary)),
            const Spacer(),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
}

/// Bandeau d'identité : dégradé de marque, initiales, rôle et note.
class _Header extends StatelessWidget {
  final User user;
  const _Header({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF15803D), Color(0xFF16A34A), Color(0xFF4ADE80)],
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withOpacity(0.35)),
            ),
            child: Text(
              _initials(user.nom),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.nom,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    if (user.verifie) ...[
                      const SizedBox(width: 6),
                      const Icon(Icons.verified,
                          size: 18, color: Colors.white),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.role.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (user.noteMoyenne > 0)
                  RatingStars(note: user.noteMoyenne, size: 15)
                else
                  Text(
                    'Pas encore noté',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ),
        ],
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

/// Carte blanche regroupant les lignes d'information, séparées finement.
class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, indent: 50, color: AppColors.border),
            children[i],
          ],
        ],
      ),
    );
  }
}
