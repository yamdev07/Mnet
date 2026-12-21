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
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) {
              return Scaffold(
                body: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _index,
                      onDestinationSelected: (i) => setState(() => _index = i),
                      labelType: NavigationRailLabelType.all,
                      groupAlignment: -0.72,
                      minWidth: 82,
                      backgroundColor: Colors.white,
                      indicatorColor: const Color(0xFFE4F0E6),
                      leading: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 22, 0, 30),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE4F0E6),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(Icons.agriculture_rounded,
                              color: Color(0xFF204D35)),
                        ),
                      ),
                      destinations: const [
                        NavigationRailDestination(
                          icon: Icon(Icons.dynamic_feed_outlined),
                          selectedIcon: Icon(Icons.dynamic_feed_rounded),
                          label: Text('Fil'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.storefront_outlined),
                          selectedIcon: Icon(Icons.storefront_rounded),
                          label: Text('Marche'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.chat_bubble_outline_rounded),
                          selectedIcon: Icon(Icons.chat_bubble_rounded),
                          label: Text('Chat'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.receipt_long_outlined),
                          selectedIcon: Icon(Icons.receipt_long_rounded),
                          label: Text('Commandes'),
                        ),
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline_rounded),
                          selectedIcon: Icon(Icons.person_rounded),
                          label: Text('Profil'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1, thickness: 1),
                    Expanded(
                      child: IndexedStack(index: _index, children: _pages),
                    ),
                  ],
                ),
              );
            }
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
      },
    );
  }
}
