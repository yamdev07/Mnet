import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../shell/main_shell.dart';

/// Écran de démarrage : affiche le logo, puis ouvre directement la marketplace.
/// L'utilisateur n'a PAS besoin de compte pour parcourir l'application ;
/// la connexion n'est demandée qu'au moment d'un achat (voir auth_guard).
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _openHome();
  }

  Future<void> _openHome() async {
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const MainShell()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.primary,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.agriculture, size: 84, color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Mnet',
              style: TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Producteurs & acheteurs, en direct',
              style: TextStyle(color: Colors.white70),
            ),
          ],
        ),
      ),
    );
  }
}
