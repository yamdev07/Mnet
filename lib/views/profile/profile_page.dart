import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../models/enums.dart';
import '../../services/auth_service.dart';
import '../../widgets/rating_stars.dart';
import '../seller/seller_products_page.dart';

/// Profil de l'utilisateur : identité, note, et raccourcis selon le rôle.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser.value;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: AuthService.instance.logout,
          ),
        ],
      ),
      body: user == null
          ? const SizedBox.shrink()
          : ListView(
              children: [
                const SizedBox(height: 20),
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.person,
                      size: 44, color: AppColors.primary),
                ),
                const SizedBox(height: 12),
                Center(
                  child: Text(
                    user.nom,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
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
                if (user.isProducteur) ...[
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.storefront,
                        color: AppColors.primary),
                    title: const Text('Mes produits'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SellerProductsPage()),
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
