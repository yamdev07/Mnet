import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/network/api_client.dart';
import '../core/network/api_endpoints.dart';
import '../models/app_notification.dart';

/// Notifications de l'utilisateur, branchées sur le backend (`/notifications`).
/// Le serveur les génère lors des événements de commande (nouvelle commande,
/// confirmation, livraison, annulation) et des avis reçus.
///
/// Rafraîchies à la connexion puis toutes les 30 s (léger ; les push FCM
/// viendront en lot L5).
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final ValueNotifier<List<AppNotification>> items =
      ValueNotifier<List<AppNotification>>([]);

  Timer? _timer;

  int get unreadCount => items.value.where((n) => !n.lu).length;

  /// Démarre le rafraîchissement périodique (appelé à la connexion).
  void start() {
    _timer?.cancel();
    refresh();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
  }

  /// Arrête le rafraîchissement et vide la liste (déconnexion).
  void stop() {
    _timer?.cancel();
    _timer = null;
    items.value = [];
  }

  Future<void> refresh() async {
    if (ApiClient.instance.token == null) return;
    try {
      final res =
          await ApiClient.instance.dio.get(ApiEndpoints.notifications);
      items.value = (res.data['notifications'] as List)
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      // Réseau indisponible : on garde la dernière liste connue.
    }
  }

  Future<void> markAllRead() async {
    if (unreadCount == 0) return;
    items.value =
        items.value.map((n) => n.lu ? n : n.copyWith(lu: true)).toList();
    try {
      await ApiClient.instance.dio.post(ApiEndpoints.notificationsRead);
    } catch (_) {}
  }
}
