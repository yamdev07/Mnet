/// Ligne de commande : un produit, une quantité et le prix figé au moment
/// de l'achat (le prix est copié pour ne pas changer si l'offre évolue).
class OrderItem {
  final String productId;
  final String titre;
  final double quantite;
  final String unite;
  final double prixUnitaire;

  const OrderItem({
    required this.productId,
    required this.titre,
    required this.quantite,
    required this.unite,
    required this.prixUnitaire,
  });

  double get sousTotal => quantite * prixUnitaire;

  factory OrderItem.fromJson(Map<String, dynamic> json) => OrderItem(
        productId: json['product_id'] as String,
        titre: json['titre'] as String,
        quantite: (json['quantite'] as num).toDouble(),
        unite: json['unite'] as String,
        prixUnitaire: (json['prix_unitaire'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'product_id': productId,
        'titre': titre,
        'quantite': quantite,
        'unite': unite,
        'prix_unitaire': prixUnitaire,
      };
}
