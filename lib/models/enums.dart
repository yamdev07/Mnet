/// Énumérations partagées du domaine Mnet.
/// Alignées sur le modèle de données (CONCEPTION_TECHNIQUE.md §4).

enum UserRole { producteur, acheteur, admin }

enum ProductUnit { kg, sac, unite, regime, litre }

enum Availability { disponible, surCommande, epuise }

enum OrderStatus { enAttente, confirmee, payee, enLivraison, livree, annulee }

enum PaymentOperator { mtnMomo, moov, celtis, carte }

enum PaymentStatus { initie, enCours, reussi, echoue, rembourse }

extension UserRoleX on UserRole {
  String get label => switch (this) {
        UserRole.producteur => 'Producteur',
        UserRole.acheteur => 'Acheteur',
        UserRole.admin => 'Administrateur',
      };

  String get api => name;

  static UserRole fromApi(String value) =>
      UserRole.values.firstWhere((r) => r.name == value,
          orElse: () => UserRole.acheteur);
}

extension ProductUnitX on ProductUnit {
  String get label => switch (this) {
        ProductUnit.kg => 'kg',
        ProductUnit.sac => 'sac',
        ProductUnit.unite => 'unité',
        ProductUnit.regime => 'régime',
        ProductUnit.litre => 'litre',
      };

  static ProductUnit fromApi(String value) =>
      ProductUnit.values.firstWhere((u) => u.name == value,
          orElse: () => ProductUnit.unite);
}

extension AvailabilityX on Availability {
  String get label => switch (this) {
        Availability.disponible => 'Disponible',
        Availability.surCommande => 'Sur commande',
        Availability.epuise => 'Épuisé',
      };
}

extension OrderStatusX on OrderStatus {
  String get label => switch (this) {
        OrderStatus.enAttente => 'En attente',
        OrderStatus.confirmee => 'Confirmée',
        OrderStatus.payee => 'Payée',
        OrderStatus.enLivraison => 'En livraison',
        OrderStatus.livree => 'Livrée',
        OrderStatus.annulee => 'Annulée',
      };
}

extension PaymentOperatorX on PaymentOperator {
  String get label => switch (this) {
        PaymentOperator.mtnMomo => 'MTN MoMo',
        PaymentOperator.moov => 'Moov Money',
        PaymentOperator.celtis => 'Celtis Cash',
        PaymentOperator.carte => 'Carte bancaire',
      };
}
