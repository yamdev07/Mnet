import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/auth_guard.dart';
import '../../core/utils/formatters.dart';
import '../../models/post.dart';
import '../../models/product.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/feed_service.dart';
import '../../services/geo_service.dart';
import '../../services/product_service.dart';
import '../../widgets/content_width.dart';
import '../../widgets/culture_visual.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/mnet_logo.dart';
import '../../widgets/notification_bell.dart';
import '../../widgets/post_card.dart';
import '../market/market_page.dart';
import '../market/product_detail_page.dart';
import 'compose_post_page.dart';

/// Accueil : bandeau de marque, panorama du marché du jour (offres proches,
/// filières), puis le fil d'actualité où le LIEU est mis en tête de chaque
/// publication (règle métier du cahier de charge).
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  late Future<_HomeData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  /// Le fil et le catalogue sont chargés ensemble : les posts citent des
  /// offres qu'on affiche alors en aperçu (titre + prix).
  Future<_HomeData> _load() async {
    final results = await Future.wait([
      FeedService.instance.feed(),
      ProductService.instance.search(),
    ]);
    final posts = results[0] as List<Post>;
    final products = results[1] as List<Product>;
    return _HomeData(
      posts: posts,
      products: GeoService.instance
          .sortByDistance(products, GeoService.instance.currentPosition),
      byId: {for (final p in products) p.id: p},
    );
  }

  Future<void> _refresh() async {
    setState(() => _future = _load());
    await _future;
  }

  /// Publier demande un compte (règle produit : lecture libre, écriture non).
  Future<void> _compose() async {
    if (!await ensureLoggedIn(context)) return;
    if (!mounted) return;
    final publie = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ComposePostPage()),
    );
    if (publie == true && mounted) {
      await _refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Publication mise en ligne')),
      );
    }
  }

  void _openProduct(Product product) => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProductDetailPage(product: product)),
      );

  Future<void> _openProductById(String id) async {
    try {
      final product = await ProductService.instance.byId(id);
      if (!mounted) return;
      _openProduct(product);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ce produit n\'est plus disponible.')),
      );
    }
  }

  void _openMarket() => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MarketPage()),
      );

  String get _city {
    final label = GeoService.instance.currentPosition.label;
    return label.contains(',') ? label.split(',').last.trim() : label;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: MnetLogo(
          subtitle: Row(
            children: [
              const Icon(Icons.place, size: 13, color: AppColors.accent),
              const SizedBox(width: 2),
              Text(
                _city,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        actions: const [NotificationBell(), SizedBox(width: 4)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _compose,
        icon: const Icon(Icons.edit_outlined),
        label: const Text('Publier'),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<_HomeData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data ??
                const _HomeData(posts: [], products: [], byId: {});
            return ListView(
              padding: const EdgeInsets.only(bottom: 92),
              children: [
                ContentWidth(child: _Hero(products: data.products)),
                if (data.products.isNotEmpty)
                  _NearbyStrip(
                    products: data.products.take(8).toList(),
                    onTap: _openProduct,
                    onSeeAll: _openMarket,
                  ),
                if (data.cultures.isNotEmpty)
                  ContentWidth(
                    child: _CultureRow(
                      cultures: data.cultures,
                      onTap: (_) => _openMarket(),
                    ),
                  ),
                ContentWidth(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 22, 16, 4),
                    child: Row(
                      children: [
                        const Text(
                          'Le fil du marché',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${data.posts.length}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (data.posts.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 40),
                    child: EmptyState(
                      icon: Icons.dynamic_feed,
                      message: 'Aucune publication pour le moment.\n'
                          'Soyez le premier à publier !',
                    ),
                  )
                else
                  ...data.posts.map(
                    (p) => ContentWidth(
                      child: PostCard(
                        post: p,
                        product:
                            p.productId == null ? null : data.byId[p.productId],
                        onTap: p.productId == null
                            ? null
                            : () => _openProductById(p.productId!),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Données agrégées de l'accueil.
class _HomeData {
  final List<Post> posts;
  final List<Product> products;
  final Map<String, Product> byId;

  const _HomeData({
    required this.posts,
    required this.products,
    required this.byId,
  });

  /// Cultures les plus représentées, pour les raccourcis de filière.
  List<String> get cultures {
    final counts = <String, int>{};
    for (final p in products) {
      counts[p.typeCulture] = (counts[p.typeCulture] ?? 0) + 1;
    }
    final list = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
    return list.take(8).toList();
  }
}

/// Bandeau d'accueil : salutation, promesse du produit et chiffres du jour.
class _Hero extends StatelessWidget {
  final List<Product> products;
  const _Hero({required this.products});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<User?>(
      valueListenable: AuthService.instance.currentUser,
      builder: (context, user, _) {
        final prenom = user?.nom.split(' ').first;
        final vendeurs = products.map((p) => p.vendeurId).toSet().length;
        final lieux = products
            .map((p) => p.localisation?.label ?? '')
            .where((l) => l.isNotEmpty)
            .toSet()
            .length;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.primaryDark,
                  AppColors.primary,
                  Color(0xFF65966A),
                ],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.25),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prenom == null
                      ? 'Le marché agricole, en direct'
                      : 'Bonjour $prenom 👋',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  user == null
                      ? 'Producteurs et acheteurs se trouvent ici, sans intermédiaire.'
                      : 'Voici ce qui bouge près de vous aujourd\'hui.',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.92),
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _stat('${products.length}', 'offres'),
                    _divider(),
                    _stat('$vendeurs', vendeurs > 1 ? 'vendeurs' : 'vendeur'),
                    _divider(),
                    _stat('$lieux', lieux > 1 ? 'localités' : 'localité'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                height: 1.1,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );

  Widget _divider() => Container(
        width: 1,
        height: 30,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        color: Colors.white.withOpacity(0.25),
      );
}

/// Carrousel des offres les plus proches.
class _NearbyStrip extends StatelessWidget {
  final List<Product> products;
  final ValueChanged<Product> onTap;
  final VoidCallback onSeeAll;

  const _NearbyStrip({
    required this.products,
    required this.onTap,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ContentWidth(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 8, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Frais près de vous',
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onSeeAll,
                  child: const Text('Tout voir'),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 168,
          child: ContentWidth(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: products.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, i) =>
                  _NearbyCard(product: products[i], onTap: onTap),
            ),
          ),
        ),
      ],
    );
  }
}

class _NearbyCard extends StatelessWidget {
  final Product product;
  final ValueChanged<Product> onTap;

  const _NearbyCard({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final distance = GeoService.instance.distanceKm(product.localisation);
    return SizedBox(
      width: 152,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => onTap(product),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 76,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        CultureVisual.tintFor(product.typeCulture),
                        const Color(0xFFF8FAFC),
                      ],
                    ),
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(19)),
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: FaIcon(
                          CultureVisual.iconFor(product.typeCulture),
                          size: 32,
                          color: CultureVisual.colorFor(product.typeCulture),
                        ),
                      ),
                      if (distance != null)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.92),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              Formatters.distanceKm(distance),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.titre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                      Text(
                        product.vendeurNom,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Formatters.priceCompact(product.prix),
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Raccourcis par filière (les cultures les plus présentes sur le marché).
class _CultureRow extends StatelessWidget {
  final List<String> cultures;
  final ValueChanged<String> onTap;

  const _CultureRow({required this.cultures, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: cultures
            .map((c) => ActionChip(
                  avatar: FaIcon(CultureVisual.iconFor(c),
                      size: 14, color: CultureVisual.colorFor(c)),
                  label: Text(c),
                  backgroundColor: AppColors.surface,
                  onPressed: () => onTap(c),
                ))
            .toList(),
      ),
    );
  }
}
