import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/login_prompt.dart';

/// Commandes : achats pour un acheteur, ventes reçues pour un producteur.
/// Le vendeur fait avancer le statut (confirmer → livraison → livrée) ;
/// l'acheteur peut annuler tant que c'est en attente et noter une fois livré.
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
              : _OrdersList(key: ValueKey(user.id), user: user),
        );
      },
    );
  }
}

class _OrdersList extends StatefulWidget {
  final User user;
  const _OrdersList({super.key, required this.user});

  @override
  State<_OrdersList> createState() => _OrdersListState();
}

class _OrdersListState extends State<_OrdersList> {
  late Future<List<Order>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Order>> _load() => widget.user.isProducteur
      ? OrderService.instance.forVendeur(widget.user.id)
      : OrderService.instance.forAcheteur(widget.user.id);

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  Future<void> _setStatus(Order order, OrderStatus statut) async {
    try {
      await OrderService.instance.updateStatus(order.id, statut);
      NotificationService.instance.refresh();
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Commande ${statut.label.toLowerCase()}')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Action impossible, réessayez.')),
      );
    }
  }

  Future<void> _confirmCancel(Order order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la commande ?'),
        content: Text(
            '${order.lignes.first.titre} — ${Formatters.price(order.montantTotal)}'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Non')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Oui, annuler'),
          ),
        ],
      ),
    );
    if (ok == true) _setStatus(order, OrderStatus.annulee);
  }

  Future<void> _review(Order order) async {
    final result = await showDialog<_ReviewResult>(
      context: context,
      builder: (_) => _ReviewDialog(vendeurNom: order.vendeurNom),
    );
    if (result == null) return;
    try {
      await ReviewService.instance.add(
        cibleId: order.vendeurId,
        note: result.note,
        commentaire: result.commentaire,
        orderId: order.id,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Merci ! Avis envoyé à ${order.vendeurNom}.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Envoi de l\'avis impossible.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: FutureBuilder<List<Order>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snapshot.data ?? [];
          if (orders.isEmpty) {
            return ListView(
              children: const [
                SizedBox(height: 120),
                EmptyState(
                  icon: Icons.receipt_long,
                  message: 'Aucune commande pour le moment.',
                ),
              ],
            );
          }
          // Les commandes qui attendent une action passent en premier.
          final sorted = [...orders]..sort((a, b) {
              if (a.estClose != b.estClose) return a.estClose ? 1 : -1;
              return b.createdAt.compareTo(a.createdAt);
            });
          return ContentWidth(
            child: ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: sorted.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _OrderCard(
              order: sorted[i],
              isSeller: widget.user.isProducteur,
              onStatus: (s) => _setStatus(sorted[i], s),
              onCancel: () => _confirmCancel(sorted[i]),
              onReview: () => _review(sorted[i]),
            ),
          ));
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final bool isSeller;
  final ValueChanged<OrderStatus> onStatus;
  final VoidCallback onCancel;
  final VoidCallback onReview;

  const _OrderCard({
    required this.order,
    required this.isSeller,
    required this.onStatus,
    required this.onCancel,
    required this.onReview,
  });

  static Color statusColor(OrderStatus s) => switch (s) {
        OrderStatus.livree => AppColors.success,
        OrderStatus.annulee => AppColors.danger,
        OrderStatus.enAttente => AppColors.warning,
        _ => const Color(0xFF2563EB),
      };

  static IconData statusIcon(OrderStatus s) => switch (s) {
        OrderStatus.enAttente => Icons.hourglass_top,
        OrderStatus.confirmee || OrderStatus.payee => Icons.check_circle_outline,
        OrderStatus.enLivraison => Icons.local_shipping_outlined,
        OrderStatus.livree => Icons.task_alt,
        OrderStatus.annulee => Icons.cancel_outlined,
      };

  List<Widget> _actions() {
    final s = order.statut;
    if (isSeller) {
      return switch (s) {
        OrderStatus.enAttente => [
            _btn('Refuser', Icons.close, onCancel, outlined: true),
            _btn('Confirmer', Icons.check,
                () => onStatus(OrderStatus.confirmee)),
          ],
        OrderStatus.confirmee || OrderStatus.payee => [
            _btn('Annuler', Icons.close, onCancel, outlined: true),
            _btn('Expédier', Icons.local_shipping_outlined,
                () => onStatus(OrderStatus.enLivraison)),
          ],
        OrderStatus.enLivraison => [
            _btn('Marquer livrée', Icons.task_alt,
                () => onStatus(OrderStatus.livree)),
          ],
        _ => const [],
      };
    }
    return switch (s) {
      OrderStatus.enAttente => [
          _btn('Annuler', Icons.close, onCancel, outlined: true),
        ],
      OrderStatus.livree => [
          _btn('Noter le vendeur', Icons.star_outline, onReview,
              outlined: true),
        ],
      _ => const [],
    };
  }

  Widget _btn(String label, IconData icon, VoidCallback onTap,
      {bool outlined = false}) {
    final child = Text(label);
    return outlined
        ? OutlinedButton.icon(
            onPressed: onTap, icon: Icon(icon, size: 18), label: child)
        : ElevatedButton.icon(
            onPressed: onTap, icon: Icon(icon, size: 18), label: child);
  }

  @override
  Widget build(BuildContext context) {
    final ligne = order.lignes.first;
    final color = statusColor(order.statut);
    final actions = _actions();
    final other = isSeller ? order.acheteurNom : order.vendeurNom;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CultureVisual(culture: ligne.titre, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${ligne.titre} × ${ligne.quantite.toStringAsFixed(0)} ${ligne.unite}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${isSeller ? 'Client' : 'Vendeur'} : ${other.isEmpty ? '—' : other}'
                        ' · ${Formatters.shortDate(order.createdAt)}',
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Formatters.price(order.montantTotal),
                  style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon(order.statut), size: 14, color: color),
                      const SizedBox(width: 5),
                      Text(
                        order.statut.label,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: color),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(child: _Timeline(statut: order.statut)),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  for (int i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    actions[i],
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Petite frise : attente → confirmée → livraison → livrée.
class _Timeline extends StatelessWidget {
  final OrderStatus statut;
  const _Timeline({required this.statut});

  static const _steps = [
    OrderStatus.enAttente,
    OrderStatus.confirmee,
    OrderStatus.enLivraison,
    OrderStatus.livree,
  ];

  @override
  Widget build(BuildContext context) {
    if (statut == OrderStatus.annulee) return const SizedBox.shrink();
    final reached = statut == OrderStatus.payee
        ? 1
        : _steps.indexOf(statut).clamp(0, _steps.length - 1);
    return Row(
      children: [
        for (int i = 0; i < _steps.length; i++) ...[
          Expanded(
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: i <= reached
                    ? _OrderCard.statusColor(statut)
                    : AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          if (i < _steps.length - 1) const SizedBox(width: 3),
        ],
      ],
    );
  }
}

class _ReviewResult {
  final int note;
  final String commentaire;
  const _ReviewResult(this.note, this.commentaire);
}

class _ReviewDialog extends StatefulWidget {
  final String vendeurNom;
  const _ReviewDialog({required this.vendeurNom});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  int _note = 5;
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Noter ${widget.vendeurNom}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setState(() => _note = i),
                  icon: Icon(
                    i <= _note ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                    size: 30,
                  ),
                ),
            ],
          ),
          TextField(
            controller: _ctrl,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Un commentaire (facultatif)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Plus tard')),
        ElevatedButton(
          onPressed: () => Navigator.pop(
              context, _ReviewResult(_note, _ctrl.text.trim())),
          child: const Text('Envoyer'),
        ),
      ],
    );
  }
}
