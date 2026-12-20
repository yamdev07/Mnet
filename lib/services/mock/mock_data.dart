import '../../models/enums.dart';
import '../../models/geo_point.dart';
import '../../models/user.dart';
import '../../models/product.dart';
import '../../models/post.dart';
import '../../models/chat_message.dart';
import '../../models/review.dart';
import '../../models/app_notification.dart';

/// Jeu de données simulées pour faire tourner l'app sans backend.
/// Coordonnées autour de Cotonou / Bohicon (Bénin).
class MockData {
  MockData._();

  static const cotonou = GeoPoint(
      latitude: 6.3703, longitude: 2.3912, label: 'Marché Dantokpa, Cotonou');
  static const bohicon = GeoPoint(
      latitude: 7.1782, longitude: 2.0667, label: 'Bohicon');
  static const porto = GeoPoint(
      latitude: 6.4969, longitude: 2.6289, label: 'Porto-Novo');

  static const producteur = User(
    id: 'u_prod_1',
    role: UserRole.producteur,
    nom: 'Ferme Awa',
    telephone: '+22997000001',
    localisation: bohicon,
    adresseTexte: 'Bohicon',
    cultures: ['Tomate', 'Piment', 'Maïs'],
    saisonnalite: 'Toute l\'année',
    noteMoyenne: 4.6,
    verifie: true,
  );

  static const acheteur = User(
    id: 'u_ach_1',
    role: UserRole.acheteur,
    nom: 'Restaurant Le Baobab',
    telephone: '+22997000002',
    localisation: cotonou,
    adresseTexte: 'Cotonou',
    noteMoyenne: 4.2,
  );

  static final List<User> vendeurs = [
    producteur,
    const User(
      id: 'u_prod_2',
      role: UserRole.producteur,
      nom: 'Coopérative Yovo',
      telephone: '+22997000003',
      localisation: porto,
      adresseTexte: 'Porto-Novo',
      cultures: ['Ananas', 'Manioc'],
      noteMoyenne: 4.8,
      verifie: true,
    ),
  ];

  static final List<Product> products = [
    const Product(
      id: 'p1',
      vendeurId: 'u_prod_1',
      vendeurNom: 'Ferme Awa',
      titre: 'Tomates fraîches',
      typeCulture: 'Tomate',
      description: 'Tomates récoltées le jour même, calibre moyen.',
      prix: 700,
      unite: ProductUnit.kg,
      quantiteDisponible: 120,
      localisation: MockData.bohicon,
      saisonnalite: 'Nov - Mars',
    ),
    const Product(
      id: 'p2',
      vendeurId: 'u_prod_1',
      vendeurNom: 'Ferme Awa',
      titre: 'Piment fort',
      typeCulture: 'Piment',
      prix: 1500,
      unite: ProductUnit.kg,
      quantiteDisponible: 30,
      localisation: MockData.bohicon,
    ),
    const Product(
      id: 'p3',
      vendeurId: 'u_prod_2',
      vendeurNom: 'Coopérative Yovo',
      titre: 'Ananas pain de sucre',
      typeCulture: 'Ananas',
      prix: 500,
      unite: ProductUnit.unite,
      quantiteDisponible: 200,
      localisation: MockData.porto,
      disponibilite: Availability.disponible,
    ),
    const Product(
      id: 'p4',
      vendeurId: 'u_prod_2',
      vendeurNom: 'Coopérative Yovo',
      titre: 'Manioc',
      typeCulture: 'Manioc',
      prix: 250,
      unite: ProductUnit.kg,
      quantiteDisponible: 0,
      localisation: MockData.porto,
      disponibilite: Availability.surCommande,
    ),
  ];

  static final List<Post> posts = [
    Post(
      id: 'post1',
      auteurId: 'u_prod_1',
      auteurNom: 'Ferme Awa',
      lieuLibelle: 'Bohicon',
      localisation: bohicon,
      contenu: 'Nouvelle récolte de tomates disponible ! Prix négociable pour '
          'les grosses quantités.',
      productId: 'p1',
      createdAt: DateTime(2026, 7, 4, 8, 30),
    ),
    Post(
      id: 'post2',
      auteurId: 'u_prod_2',
      auteurNom: 'Coopérative Yovo',
      lieuLibelle: 'Porto-Novo',
      localisation: porto,
      contenu: 'Ananas pain de sucre à prix grossiste cette semaine.',
      productId: 'p3',
      createdAt: DateTime(2026, 7, 3, 17, 0),
    ),
  ];

  static final List<ChatMessage> chat = [
    ChatMessage(
      id: 'm1',
      salonId: 'general',
      auteurId: 'u_prod_2',
      auteurNom: 'Coopérative Yovo',
      contenu: 'Bonjour à tous, qui cherche du manioc en gros ?',
      createdAt: DateTime(2026, 7, 4, 9, 0),
    ),
    ChatMessage(
      id: 'm2',
      salonId: 'general',
      auteurId: 'u_ach_1',
      auteurNom: 'Restaurant Le Baobab',
      contenu: 'Moi je cherche des tomates pour la semaine.',
      createdAt: DateTime(2026, 7, 4, 9, 5),
    ),
  ];

  static final List<Review> reviews = [
    Review(
      id: 'r1',
      auteurId: 'u_ach_1',
      auteurNom: 'Restaurant Le Baobab',
      cibleId: 'u_prod_1',
      note: 5,
      commentaire: 'Produits toujours frais, livraison à l\'heure.',
      createdAt: DateTime(2026, 6, 20),
    ),
  ];

  static final List<AppNotification> notifications = [
    AppNotification(
      id: 'n1',
      userId: 'u_ach_1',
      type: 'offre',
      titre: 'Nouvelle offre près de vous',
      message: 'Ferme Awa a publié des tomates fraîches à Bohicon.',
      createdAt: DateTime(2026, 7, 4, 8, 35),
    ),
    AppNotification(
      id: 'n2',
      userId: 'u_ach_1',
      type: 'commande',
      titre: 'Commande confirmée',
      message: 'Votre commande d\'ananas a été confirmée par le vendeur.',
      createdAt: DateTime(2026, 7, 3, 18, 0),
    ),
    AppNotification(
      id: 'n3',
      userId: 'u_ach_1',
      type: 'livraison',
      titre: 'Rappel de livraison',
      message: 'Livraison prévue demain matin entre 8h et 10h.',
      lu: true,
      createdAt: DateTime(2026, 7, 2, 12, 0),
    ),
  ];
}
