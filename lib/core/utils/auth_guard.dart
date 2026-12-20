import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../views/auth/login_page.dart';

/// Garantit qu'un utilisateur est connecté avant une action réservée
/// (ex. passer une commande). Si ce n'est pas le cas, ouvre la connexion et
/// renvoie `true` uniquement si l'utilisateur s'est authentifié.
///
/// Règle produit : un acheteur peut naviguer librement ; le compte n'est
/// exigé qu'au moment de l'achat (cahier de charge : « profil volontaire »).
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (AuthService.instance.isLoggedIn) return true;
  final result = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => const LoginPage()),
  );
  return result == true && AuthService.instance.isLoggedIn;
}
