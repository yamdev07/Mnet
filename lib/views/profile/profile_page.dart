import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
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
              : _ProfileBody(user: user),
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
      children: [
        const SizedBox(height: 20),
        Center(
          child: CircleAvatar(
            radius: 42,
            backgroundColor: AppColors.primaryLight,
            child: Text(
              _initials(user.nom),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  user.nom,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              if (user.verifie) ...[
                const SizedBox(width: 6),
                const Icon(Icons.verified,
                    size: 20, color: AppColors.primary),
              ],
            ],
          ),
        ),
        Center(
          child: Text(
            user.role.label,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ),
        const SizedBox(height: 8),
        Center(child: RatingStars(note: user.noteMoyenne)),
        const SizedBox(height: 24),
        ListTile(
          leading: const Icon(Icons.phone),
          title: const Text('Téléphone'),
          subtitle: Text(user.telephone),
        ),
        if (user.adresseTexte != null)
          ListTile(
            leading: const Icon(Icons.place),
            title: const Text('Localisation'),
            subtitle: Text(user.adresseTexte!),
          ),
        if (user.saisonnalite != null)
          ListTile(
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Saisonnalité'),
            subtitle: Text(user.saisonnalite!),
          ),
        if (user.isProducteur) ...[
          if (user.cultures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ce que je vends',
                    style: TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: user.cultures
                        .map((c) => Chip(
                              label: Text(c),
                              backgroundColor: AppColors.primaryLight,
                              side: BorderSide.none,
                            ))
                        .toList(),
                  ),
                ],
              ),
            ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.storefront, color: AppColors.primary),
            title: const Text('Espace vendeur'),
            subtitle: const Text('Back office adapté à votre filière'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SellerProductsPage()),
            ),
          ),
        ],
      ],
    );
  }

  static String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}
