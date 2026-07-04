import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import 'mock/mock_data.dart';

/// Notifications de l'utilisateur (nouvelles offres, commandes, livraisons).
/// Exposées via un [ValueNotifier] pour mettre à jour la cloche du header.
/// Branchera les push FCM + `/notifications` en lot L5.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final ValueNotifier<List<AppNotification>> items =
      ValueNotifier<List<AppNotification>>([...MockData.notifications]);

  int get unreadCount => items.value.where((n) => !n.lu).length;

  void markAllRead() {
    items.value =
        items.value.map((n) => n.lu ? n : n.copyWith(lu: true)).toList();
  }
}
