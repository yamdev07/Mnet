import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/product_card.dart';
import 'product_detail_page.dart';

/// Marché : recherche et filtrage des produits (culture, prix, disponibilité).
class MarketPage extends StatefulWidget {
  const MarketPage({super.key});

  @override
  State<MarketPage> createState() => _MarketPageState();
}

class _MarketPageState extends State<MarketPage> {
  final _searchCtrl = TextEditingController();
  bool _disponibleUniquement = false;
  String? _culture;
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = ProductService.instance.search();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _runSearch() {
    setState(() {
      _future = ProductService.instance.search(
        query: _searchCtrl.text,
        typeCulture: _culture,
        disponibleUniquement: _disponibleUniquement,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final cultures = ProductService.instance.culturesDisponibles;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Marché'),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          ContentWidth(
            maxWidth: 900,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => _runSearch(),
                decoration: InputDecoration(
                  hintText: 'Rechercher un produit, une culture…',
                  prefixIcon:
                      const Icon(Icons.search, color: AppColors.textFaint),
                  suffixIcon: _searchCtrl.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            _runSearch();
                          },
                        ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ContentWidth(
              maxWidth: 900,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  FilterChip(
                    label: const Text('Disponibles'),
                    selected: _disponibleUniquement,
                    showCheckmark: false,
                    avatar: Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: _disponibleUniquement
                          ? AppColors.primaryDark
                          : AppColors.textSecondary,
                    ),
                    selectedColor: AppColors.primaryLight,
                    onSelected: (v) {
                      _disponibleUniquement = v;
                      _runSearch();
                    },
                  ),
                  const SizedBox(width: 8),
                  for (final c in cultures) ...[
                    FilterChip(
                      label: Text(c),
                      selected: _culture == c,
                      showCheckmark: false,
                      avatar: FaIcon(
                        CultureVisual.iconFor(c),
                        size: 13,
                        color: CultureVisual.colorFor(c),
                      ),
                      selectedColor: AppColors.primaryLight,
                      onSelected: (v) {
                        _culture = v ? c : null;
                        _runSearch();
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final products = snapshot.data ?? [];
                if (products.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    message: 'Aucun produit ne correspond à votre recherche.',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    _runSearch();
                    await _future;
                  },
                  child: ContentWidth(
                    maxWidth: 900,
                    // La grille s'élargit avec l'écran plutôt que d'étirer
                    // les cartes : 2 colonnes sur mobile, jusqu'à 4 au large.
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final colonnes = (c.maxWidth / 210).floor().clamp(2, 4);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: colonnes,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          itemCount: products.length,
                          itemBuilder: (context, i) => ProductCard(
                            product: products[i],
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ProductDetailPage(product: products[i]),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
