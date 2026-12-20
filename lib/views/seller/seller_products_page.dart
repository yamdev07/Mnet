import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/agri_domain.dart';
import '../../models/enums.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/order_service.dart';
import '../../services/product_service.dart';
import '../../widgets/availability_badge.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/empty_state.dart';
import '../orders/orders_page.dart';
import 'add_product_page.dart';

/// Back office vendeur — interface dédiée à la filière du producteur.
/// Selon ce qu'il vend (ses cultures), on affiche sa/ses filière(s), des
/// ajouts rapides adaptés, ses statistiques et son catalogue.
class SellerProductsPage extends StatefulWidget {
  const SellerProductsPage({super.key});

  @override
  State<SellerProductsPage> createState() => _SellerProductsPageState();
}

class _SellerProductsPageState extends State<SellerProductsPage> {
  List<Product> _products = [];
  int _pendingOrders = 0;
  bool _loading = true;

  User? get _user => AuthService.instance.currentUser.value;

  List<AgriDomain> get _domains =>
      AgriDomains.fromCultures(_user?.cultures ?? const []);

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final user = _user;
    if (user == null) return;
    setState(() => _loading = true);
    final results = await Future.wait([
      ProductService.instance.byVendeur(user.id),
      OrderService.instance.forVendeur(user.id).catchError((_) => <Order>[]),
    ]);
    if (!mounted) return;
    setState(() {
      _products = results[0] as List<Product>;
      _pendingOrders = (results[1] as List<Order>)
          .where((o) => o.statut == OrderStatus.enAttente)
          .length;
      _loading = false;
    });
  }

  Future<void> _openAdd({
    String? culture,
    ProductUnit? unit,
  }) async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => AddProductPage(
          initialCulture: culture,
          initialUnit: unit,
        ),
      ),
    );
    if (created == true) _reload();
  }

  double get _stockTotal =>
      _products.fold(0, (sum, p) => sum + p.quantiteDisponible);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Espace vendeur')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAdd(),
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _reload,
              child: ContentWidth(
                child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  _DomainHeader(domains: _domains),
                  const SizedBox(height: 16),
                  _statsRow(),
                  const SizedBox(height: 20),
                  _quickAdd(),
                  const SizedBox(height: 20),
                  const Text(
                    'Mon catalogue',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (_products.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 24),
                      child: EmptyState(
                        icon: Icons.inventory_2_outlined,
                        message: 'Aucun produit en ligne. Utilisez les ajouts '
                            'rapides ci-dessus pour démarrer.',
                      ),
                    )
                  else
                    ..._products.map(_productTile),
                ],
              ),
            ),
            ),
    );
  }

  Widget _statsRow() {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.inventory_2_outlined,
            value: '${_products.length}',
            label: 'Produits',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.scale_outlined,
            value: _stockTotal.toStringAsFixed(0),
            label: 'Stock total',
            color: AppColors.accent,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatCard(
            icon: Icons.receipt_long_outlined,
            value: '$_pendingOrders',
            label: 'À traiter',
            color: _pendingOrders > 0
                ? AppColors.danger
                : AppColors.textSecondary,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const OrdersPage()),
            ).then((_) => _reload()),
          ),
        ),
      ],
    );
  }

  Widget _quickAdd() {
    // Suggestions issues des filières du producteur, hors produits déjà en ligne.
    final already =
        _products.map((p) => p.typeCulture.toLowerCase()).toSet();
    final seen = <String>{};
    final items = <MapEntry<String, ProductUnit>>[];
    for (final d in _domains) {
      final info = AgriDomains.info(d);
      for (final s in info.suggestions) {
        final key = s.toLowerCase();
        if (already.contains(key) || seen.contains(key)) continue;
        seen.add(key);
        items.add(MapEntry(s, info.defaultUnit));
      }
    }
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ajouts rapides pour votre filière',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items
              .map((e) => ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: Text(e.key),
                    onPressed: () => _openAdd(culture: e.key, unit: e.value),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _productTile(Product p) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CultureVisual(culture: p.typeCulture, size: 40),
        title: Text(p.titre,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Row(
          children: [
            Text(
                'Stock : ${p.quantiteDisponible.toStringAsFixed(0)} ${p.unite.label} · '),
            AvailabilityBadge(availability: p.disponibilite),
          ],
        ),
        trailing: Text(
          Formatters.pricePerUnit(p.prix, p.unite.label),
          style: const TextStyle(
              fontWeight: FontWeight.w700, color: AppColors.primaryDark),
        ),
      ),
    );
  }
}

/// Bandeau des filières du producteur (interface dédiée à son domaine).
class _DomainHeader extends StatelessWidget {
  final List<AgriDomain> domains;
  const _DomainHeader({required this.domains});

  @override
  Widget build(BuildContext context) {
    final infos = domains.map(AgriDomains.info).toList();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Votre filière',
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: infos
                .map((info) => Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(info.icon, color: Colors.white, size: 17),
                          const SizedBox(width: 6),
                          Text(
                            info.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 10),
              Text(
                value,
                style: TextStyle(
                    fontSize: 22, fontWeight: FontWeight.w800, color: color),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
