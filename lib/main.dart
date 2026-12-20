import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'services/auth_service.dart';
import 'views/splash/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Initialise les données de locale pour le formatage des dates en français.
  await initializeDateFormatting('fr_FR', null);
  // Recharge la session (profil) persistée.
  await AuthService.instance.restore();
  runApp(const MnetApp());
}

/// Application Mnet — mise en relation acheteurs & vendeurs agricoles.
class MnetApp extends StatelessWidget {
  const MnetApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const SplashPage(),
    );
  }
}
