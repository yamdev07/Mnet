import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state.dart';

/// Commandes : achats pour un acheteur, ventes reçues pour un producteur.
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Order>> _load() {
    final user = AuthService.instance.currentUser.value;
    if (user == null) return Future.value([]);
    return user.isProducteur
        ? OrderService.instance.forVendeur(user.id)
        : OrderService.instance.forAcheteur(user.id);
  }

  @override
  Widget build(BuildContext context) {
    final isProducteur =
        AuthService.instance.currentUser.value?.isProducteur ?? false;
    return Scaffold(
      appBar: AppBar(
        title: Text(isProducteur ? 'Ventes reçues' : 'Mes commandes'),
      ),
      body: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return const EmptyState(
              icon: Icons.receipt_long,
              message: 'Aucune commande pour le moment.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) => _OrderTile(order: orders[i]),
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final Order order;
  const _OrderTile({required this.order});

  Color get _statusColor => switch (order.statut) {
        OrderStatus.livree => AppColors.success,
        OrderStatus.annulee => AppColors.danger,
        _ => AppColors.warning,
      };

  @override
  Widget build(BuildContext context) {
    final ligne = order.lignes.first;
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.primaryLight,
          child: Icon(Icons.shopping_basket, color: AppColors.primary),
        ),
        title: Text('${ligne.titre} × ${ligne.quantite} ${ligne.unite}'),
        subtitle: Text(
          '${order.vendeurNom} · ${Formatters.shortDate(order.createdAt)}',
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              Formatters.price(order.montantTotal),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              order.statut.label,
              style: TextStyle(fontSize: 12, color: _statusColor),
            ),
          ],
        ),
      ),
    );
  }
}
