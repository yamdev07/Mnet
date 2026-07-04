import 'package:flutter/foundation.dart';
import '../models/enums.dart';
import '../models/user.dart';
import 'mock/mock_data.dart';

/// Gère la session utilisateur. Expose l'utilisateur courant via un
/// [ValueNotifier] pour que l'UI se reconstruise à la connexion/déconnexion.
///
/// Implémentation actuelle : simulée (lot L1 branchera /auth/* sur l'API JWT).
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final ValueNotifier<User?> currentUser = ValueNotifier<User?>(null);

  bool get isLoggedIn => currentUser.value != null;

  /// Connexion simulée : renvoie un compte de démonstration selon le rôle.
  Future<User> login({
    required String telephone,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final user = role == UserRole.producteur
        ? MockData.producteur
        : MockData.acheteur;
    currentUser.value = user;
    return user;
  }

  /// Inscription simulée (téléphone + mot de passe + rôle).
  Future<User> register({
    required String nom,
    required String telephone,
    required String password,
    required UserRole role,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final user = User(
      id: 'u_${DateTime.now().microsecondsSinceEpoch}',
      role: role,
      nom: nom,
      telephone: telephone,
    );
    currentUser.value = user;
    return user;
  }

  void logout() => currentUser.value = null;
}
