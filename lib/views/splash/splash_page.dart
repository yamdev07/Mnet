import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../services/auth_service.dart';
import '../auth/login_page.dart';
import '../shell/main_shell.dart';

/// Point d'entrée : décide d'afficher l'app ou l'écran de connexion selon
/// qu'une session existe (rôle d'un futur `AuthGate` branché sur le JWT).
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        if (user == null) return const LoginPage();
        return const MainShell();
      },
    );
  }
}

/// Écran d'accroche visuel (logo), réutilisable au démarrage.
class SplashLogo extends StatelessWidget {
  const SplashLogo({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.agriculture, size: 72, color: Colors.white),
            SizedBox(height: 12),
            Text(
              'Mnet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
