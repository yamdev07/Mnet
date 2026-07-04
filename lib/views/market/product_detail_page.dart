import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/auth_guard.dart';
import '../../models/enums.dart';
import '../../models/product.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../widgets/availability_badge.dart';
import '../chat/chat_page.dart';

/// Détail d'un produit : infos, négociation (chat) et passage de commande.
class ProductDetailPage extends StatelessWidget {
  final Product product;

  const ProductDetailPage({super.key, required this.product});

  Future<void> _order(BuildContext context) async {
    // L'achat exige un compte : on ouvre la connexion si nécessaire.
    if (!await ensureLoggedIn(context)) return;
    final user = AuthService.instance.currentUser.value;
    if (user == null) return;
    await OrderService.instance.placeOrder(
      acheteurId: user.id,
      product: product,
      quantite: 1,
    );
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Commande envoyée au vendeur')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(product.titre)),
      body: ListView(
        children: [
          Container(
            height: 200,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primaryLight, Color(0xFFF0FDF4)],
              ),
            ),
            child: const Icon(Icons.eco, size: 84, color: AppColors.primary),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.titre,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Formatters.pricePerUnit(product.prix, product.unite.label),
                  style: const TextStyle(
                    fontSize: 20,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                AvailabilityBadge(availability: product.disponibilite),
                const SizedBox(height: 16),
                _infoRow(Icons.store, 'Vendeur', product.vendeurNom),
                _infoRow(Icons.inventory_2, 'Stock',
                    '${product.quantiteDisponible} ${product.unite.label}'),
                if (product.saisonnalite != null)
                  _infoRow(Icons.calendar_today, 'Saison',
                      product.saisonnalite!),
                if (product.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(product.description),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ChatPage()),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Négocier'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: product.disponibilite == Availability.epuise
                            ? null
                            : () => _order(context),
                        icon: const Icon(Icons.shopping_cart),
                        label: const Text('Commander'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text('$label : ',
              style: const TextStyle(color: AppColors.textSecondary)),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}
