import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/login_prompt.dart';

/// Commandes : achats pour un acheteur, ventes reçues pour un producteur.
/// Écran réservé aux comptes connectés.
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<User?>(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        final isProducteur = user?.isProducteur ?? false;
        return Scaffold(
          appBar: AppBar(
            title: Text(isProducteur ? 'Ventes reçues' : 'Mes commandes'),
          ),
          body: user == null
              ? const LoginPrompt(
                  message: 'Connectez-vous pour suivre vos commandes.',
                )
              : _OrdersList(user: user),
        );
      },
    );
  }
}

class _OrdersList extends StatefulWidget {
  final User user;
  const _OrdersList({required this.user});

  @override
  State<_OrdersList> createState() => _OrdersListState();
}

class _OrdersListState extends State<_OrdersList> {
  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.user.isProducteur
        ? OrderService.instance.forVendeur(widget.user.id)
        : OrderService.instance.forAcheteur(widget.user.id);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Order>>(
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
