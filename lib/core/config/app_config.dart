/// Configuration globale de l'application Mnet.
///
/// [useMockData] permet de faire tourner l'app sans backend : les services
/// renvoient des données en mémoire (voir `services/mock/mock_data.dart`).
/// Passer à `false` une fois l'API custom disponible.
class AppConfig {
  AppConfig._();

  static const String appName = 'Mnet';

  /// Tant que le backend n'est pas prêt, on travaille sur des données simulées.
  static const bool useMockData = true;

  /// URL de base de l'API custom (voir docs/CONCEPTION_TECHNIQUE.md §5).
  static const String apiBaseUrl = 'https://api.mnet.local/api/v1';

  /// Namespace WebSocket (chat public, fil temps réel).
  static const String wsUrl = 'wss://api.mnet.local/ws';

  /// Devise affichée dans toute l'application.
  static const String currency = 'FCFA';
}
