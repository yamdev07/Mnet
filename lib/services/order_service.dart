import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/order.dart';
import '../models/product.dart';

/// Commandes, branchées sur le backend réel (`/orders`).
/// Le serveur renvoie les commandes où l'utilisateur est acheteur OU vendeur ;
/// on filtre selon le rôle via [forAcheteur] / [forVendeur].
class OrderService {
  OrderService._();
  static final OrderService instance = OrderService._();

  Future<Order> placeOrder({
    required String acheteurId,
    required Product product,
    required double quantite,
  }) async {
    final res = await ApiClient.instance.dio.post(
      ApiEndpoints.orders,
      data: {'product_id': product.id, 'quantite': quantite},
    );
    return Order.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Order>> _mine() async {
    final res = await ApiClient.instance.dio.get(ApiEndpoints.orders);
    return (res.data['orders'] as List)
        .map((e) => Order.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<Order>> forAcheteur(String acheteurId) async {
    final all = await _mine();
    return all.where((o) => o.acheteurId == acheteurId).toList();
  }

  Future<List<Order>> forVendeur(String vendeurId) async {
    final all = await _mine();
    return all.where((o) => o.vendeurId == vendeurId).toList();
  }
}
