import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../feed/feed_page.dart';
import '../market/market_page.dart';
import '../chat/chat_page.dart';
import '../orders/orders_page.dart';
import '../profile/profile_page.dart';

/// Coquille principale avec la navigation par onglets, commune aux 3 profils.
/// Onglets : Fil · Marché · Chat · Commandes · Profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  static const _pages = [
    FeedPage(),
    MarketPage(),
    ChatPage(),
    OrdersPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    // On lit l'utilisateur pour reconstruire si le rôle change.
    return ValueListenableBuilder(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        return Scaffold(
          body: IndexedStack(index: _index, children: _pages),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.dynamic_feed), label: 'Fil'),
              NavigationDestination(
                  icon: Icon(Icons.storefront), label: 'Marché'),
              NavigationDestination(
                  icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
              NavigationDestination(
                  icon: Icon(Icons.receipt_long), label: 'Commandes'),
              NavigationDestination(
                  icon: Icon(Icons.person_outline), label: 'Profil'),
            ],
          ),
        );
      },
    );
  }
}
