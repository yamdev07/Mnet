import '../models/enums.dart';
import '../models/order.dart';
import '../models/order_item.dart';
import '../models/product.dart';

/// Gestion des commandes côté acheteur et vendeur.
/// Branchera `POST /orders`, `GET /orders`, `PATCH /orders/:id/status` (lot L4).
class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();

  final List<Order> _orders = [];

  /// Passe une commande d'un produit pour une quantité donnée.
  Future<Order> placeOrder({
    required String acheteurId,
    required Product product,
    required double quantite,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final order = Order(
      id: 'o_${DateTime.now().microsecondsSinceEpoch}',
      acheteurId: acheteurId,
      vendeurId: product.vendeurId,
      vendeurNom: product.vendeurNom,
      lignes: [
        OrderItem(
          productId: product.id,
          titre: product.titre,
          quantite: quantite,
          unite: product.unite.label,
          prixUnitaire: product.prix,
        ),
      ],
      createdAt: DateTime.now(),
    );
    _orders.insert(0, order);
    return order;
  }

  /// Commandes d'un acheteur.
  Future<List<Order>> forAcheteur(String acheteurId) async =>
      _orders.where((o) => o.acheteurId == acheteurId).toList();

  /// Commandes reçues par un vendeur.
  Future<List<Order>> forVendeur(String vendeurId) async =>
      _orders.where((o) => o.vendeurId == vendeurId).toList();

  Future<void> updateStatus(String orderId, OrderStatus statut) async {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final o = _orders[index];
    _orders[index] = Order(
      id: o.id,
      acheteurId: o.acheteurId,
      vendeurId: o.vendeurId,
      vendeurNom: o.vendeurNom,
      lignes: o.lignes,
      statut: statut,
      createdAt: o.createdAt,
    );
  }
}
