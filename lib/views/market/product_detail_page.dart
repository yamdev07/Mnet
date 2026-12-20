import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/auth_guard.dart';
import '../../models/enums.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../services/auth_service.dart';
import '../../services/geo_service.dart';
import '../../services/order_service.dart';
import '../../services/review_service.dart';
import '../../widgets/availability_badge.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/rating_stars.dart';
import '../chat/chat_page.dart';

/// Détail d'un produit : infos, avis du vendeur, négociation (chat) et
/// passage de commande avec choix de la quantité.
class ProductDetailPage extends StatefulWidget {
  final Product product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  Product get product => widget.product;
  late final Future<List<Review>> _reviews =
      ReviewService.instance.forUser(product.vendeurId);

  Future<void> _order() async {
    // L'achat exige un compte : on ouvre la connexion si nécessaire.
    if (!await ensureLoggedIn(context)) return;
    final user = AuthService.instance.currentUser.value;
    if (user == null || !mounted) return;
    if (user.id == product.vendeurId) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Vous ne pouvez pas commander votre propre produit')));
      return;
    }
    final qte = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _QuantitySheet(product: product),
    );
    if (qte == null || !mounted) return;
    try {
      await OrderService.instance.placeOrder(
        acheteurId: user.id,
        product: product,
        quantite: qte,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Commande de $qte ${product.unite.label} envoyée à ${product.vendeurNom}'),
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Échec de la commande, réessayez.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final distance = GeoService.instance.distanceKm(product.localisation);
    return Scaffold(
      appBar: AppBar(title: Text(product.titre)),
      body: ContentWidth(
        child: ListView(
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CultureVisual.tintFor(product.typeCulture),
                  const Color(0xFFF8FAFC),
                ],
              ),
            ),
            child: Center(
              child: FaIcon(
                CultureVisual.iconFor(product.typeCulture),
                size: 76,
                color: CultureVisual.colorFor(product.typeCulture),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.titre,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  Formatters.pricePerUnit(product.prix, product.unite.label),
                  style: const TextStyle(
                    fontSize: 20,
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                AvailabilityBadge(availability: product.disponibilite),
                const SizedBox(height: 16),
                _infoRow(Icons.store, 'Vendeur', product.vendeurNom),
                _infoRow(Icons.inventory_2, 'Stock',
                    '${product.quantiteDisponible.toStringAsFixed(0)} ${product.unite.label}'),
                if (product.localisation != null)
                  _infoRow(
                    Icons.place,
                    'Lieu',
                    distance == null
                        ? product.localisation!.label
                        : '${product.localisation!.label} · ${Formatters.distanceKm(distance)}',
                  ),
                if (product.saisonnalite != null)
                  _infoRow(Icons.calendar_today, 'Saison',
                      product.saisonnalite!),
                if (product.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(product.description,
                      style: const TextStyle(height: 1.4)),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const ChatPage()),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline),
                        label: const Text('Négocier'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: product.disponibilite == Availability.epuise
                            ? null
                            : _order,
                        icon: const Icon(Icons.shopping_cart),
                        label: const Text('Commander'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  'Avis sur le vendeur',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                FutureBuilder<List<Review>>(
                  future: _reviews,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(
                            child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2))),
                      );
                    }
                    final reviews = snap.data ?? [];
                    if (reviews.isEmpty) {
                      return const Text(
                        'Pas encore d\'avis sur ce vendeur.',
                        style: TextStyle(color: AppColors.textSecondary),
                      );
                    }
                    final avg = reviews.fold<int>(0, (s, r) => s + r.note) /
                        reviews.length;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            RatingStars(note: avg, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              '(${reviews.length} avis)',
                              style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ...reviews.take(3).map(_reviewTile),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _reviewTile(Review r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(r.auteurNom,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              RatingStars(note: r.note.toDouble(), size: 14),
            ],
          ),
          if (r.commentaire.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(r.commentaire,
                style: const TextStyle(
                    color: AppColors.textSecondary, height: 1.3)),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text('$label : ',
              style: const TextStyle(color: AppColors.textSecondary)),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

/// Feuille de choix de la quantité avec le total calculé en direct.
class _QuantitySheet extends StatefulWidget {
  final Product product;
  const _QuantitySheet({required this.product});

  @override
  State<_QuantitySheet> createState() => _QuantitySheetState();
}

class _QuantitySheetState extends State<_QuantitySheet> {
  late final TextEditingController _ctrl = TextEditingController(text: '1');

  double get _qte => double.tryParse(_ctrl.text.replaceAll(',', '.')) ?? 0;
  double get _max => widget.product.quantiteDisponible;
  bool get _surCommande =>
      widget.product.disponibilite == Availability.surCommande;
  bool get _valide => _qte > 0 && (_surCommande || _qte <= _max);

  void _set(double v) {
    final clamped = v < 1 ? 1.0 : v;
    _ctrl.text = clamped == clamped.roundToDouble()
        ? clamped.toStringAsFixed(0)
        : clamped.toString();
    setState(() {});
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CultureVisual(culture: p.typeCulture, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.titre,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    Text(
                      Formatters.pricePerUnit(p.prix, p.unite.label),
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            'Quantité (${p.unite.label})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              IconButton.outlined(
                onPressed: _qte > 1 ? () => _set(_qte - 1) : null,
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                      decimal: true),
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: () => _set(_qte + 1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _surCommande
                ? 'Sur commande : le vendeur confirmera le délai.'
                : 'Stock disponible : ${_max.toStringAsFixed(0)} ${p.unite.label}',
            style: TextStyle(
              fontSize: 12,
              color: !_surCommande && _qte > _max
                  ? AppColors.danger
                  : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Total',
                  style: TextStyle(color: AppColors.textSecondary)),
              Text(
                Formatters.price(_qte * p.prix),
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  _valide ? () => Navigator.pop(context, _qte) : null,
              icon: const Icon(Icons.check),
              label: const Text('Confirmer la commande'),
            ),
          ),
        ],
      ),
    );
  }
}
