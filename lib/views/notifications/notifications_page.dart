import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/app_notification.dart';
import '../../services/notification_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/empty_state.dart';

/// Liste des notifications (nouvelles offres, commandes, livraisons).
/// L'ouverture marque tout comme lu.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  @override
  void initState() {
    super.initState();
    // Marque comme lu après le premier rendu.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      NotificationService.instance.refresh().then((_) =>
          NotificationService.instance.markAllRead());
    });
  }

  IconData _icon(String type) => switch (type) {
        'offre' => Icons.local_offer_outlined,
        'commande' => Icons.receipt_long_outlined,
        'livraison' => Icons.local_shipping_outlined,
        'avis' => Icons.star_outline,
        _ => Icons.notifications_none,
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: ValueListenableBuilder<List<AppNotification>>(
        valueListenable: NotificationService.instance.items,
        builder: (context, items, _) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none,
              message: 'Aucune notification pour le moment.',
            );
          }
          return ContentWidth(
            child: ListView.separated(
            padding: const EdgeInsets.all(14),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, i) {
              final n = items[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(_icon(n.type), color: AppColors.primaryDark),
                  ),
                  title: Text(
                    n.titre,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(n.message),
                  trailing: Text(
                    Formatters.relativeTime(n.createdAt),
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.textFaint),
                  ),
                  isThreeLine: true,
                ),
              );
            },
          ));
        },
      ),
    );
  }
}
