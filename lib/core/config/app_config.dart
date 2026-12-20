/// Configuration globale de l'application Mnet.
class AppConfig {
  AppConfig._();

  static const String appName = 'Mnet';

  /// Le backend réel (backend_server/) est branché : plus de données simulées.
  static const bool useMockData = false;

  /// Hôte du backend pour l'app NATIVE (Android/iOS/desktop) : IP du PC qui
  /// fait tourner `dart run backend_server/server.dart` sur le même Wi-Fi.
  /// Sur le web, l'URL est déduite de la page (l'app est servie par le backend).
  /// Surcharge possible à la compilation :
  ///   flutter build apk --dart-define=MNET_HOST=192.168.1.50:8090
  static const String backendHost = String.fromEnvironment(
    'MNET_HOST',
    defaultValue: '192.168.100.7:8090',
  );

  /// URL de base de l'API custom (voir docs/CONCEPTION_TECHNIQUE.md §5).
  /// Vrai si MNET_HOST a été fourni explicitement (--dart-define) : dans ce
  /// cas le web l'utilise aussi (utile avec `flutter run -d chrome`).
  static const bool hasExplicitHost = bool.hasEnvironment('MNET_HOST');

  static const String apiBaseUrl = 'http://$backendHost/api/v1';

  /// Namespace WebSocket (chat public, fil temps réel).
  static const String wsUrl = 'ws://$backendHost/ws';

  /// Devise affichée dans toute l'application.
  static const String currency = 'FCFA';
}
