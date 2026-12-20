import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

/// Visuel d'une culture : icône dessinée + teinte de fond, en attendant les
/// photos (upload en lot L2). Aucun asset à embarquer, aucun emoji : le rendu
/// reste cohérent d'un appareil à l'autre.
class CultureVisual extends StatelessWidget {
  final String culture;
  final double size;
  final BorderRadius? borderRadius;

  const CultureVisual({
    super.key,
    required this.culture,
    this.size = 42,
    this.borderRadius,
  });

  /// Familles de cultures → icône + couleur. L'ordre compte : on retient la
  /// première famille dont un mot-clé apparaît dans le libellé.
  static const List<_Family> _families = [
    _Family(['piment', 'poivron'], FontAwesomeIcons.pepperHot, Color(0xFFDC2626)),
    _Family(['carotte', 'igname', 'manioc', 'patate', 'pomme de terre', 'tubercule', 'gari', 'taro'],
        FontAwesomeIcons.carrot, Color(0xFFEA580C)),
    _Family(['salade', 'laitue', 'gombo', 'epinard', 'épinard', 'chou', 'feuille', 'legume-feuille'],
        FontAwesomeIcons.leaf, Color(0xFF15803D)),
    _Family(['orange', 'citron', 'agrume', 'mandarine', 'pamplemousse'],
        FontAwesomeIcons.lemon, Color(0xFFCA8A04)),
    _Family(['riz', 'rice'], FontAwesomeIcons.bowlRice, Color(0xFF78716C)),
    _Family(['mais', 'maïs', 'ble', 'blé', 'soja', 'haricot', 'niebe', 'niébé',
      'sorgho', 'mil', 'cereale', 'céréale', 'arachide', 'sesame', 'sésame'],
        FontAwesomeIcons.wheatAwn, Color(0xFFB45309)),
    _Family(['oeuf', 'œuf', 'oeufs', 'œufs'], FontAwesomeIcons.egg, Color(0xFFD97706)),
    _Family(['poulet', 'volaille', 'pintade', 'canard', 'dinde'],
        FontAwesomeIcons.drumstickBite, Color(0xFF92400E)),
    _Family(['poisson', 'tilapia', 'silure'], FontAwesomeIcons.fish, Color(0xFF0891B2)),
    _Family(['crevette', 'gambas'], FontAwesomeIcons.shrimp, Color(0xFFDB2777)),
    _Family(['boeuf', 'bœuf', 'mouton', 'chevre', 'chèvre', 'porc', 'betail', 'bétail', 'viande'],
        FontAwesomeIcons.cow, Color(0xFF7C2D12)),
    _Family(['miel'], FontAwesomeIcons.jar, Color(0xFFD97706)),
    _Family(['lait', 'yaourt'], FontAwesomeIcons.bottleWater, Color(0xFF0284C7)),
    _Family(['fromage'], FontAwesomeIcons.cheese, Color(0xFFCA8A04)),
    _Family(['cafe', 'café'], FontAwesomeIcons.mugHot, Color(0xFF78350F)),
    _Family(['cacao', 'noix', 'coco', 'karite', 'karité'],
        FontAwesomeIcons.seedling, Color(0xFF166534)),
    _Family(['tomate', 'ananas', 'mangue', 'papaye', 'pasteque', 'pastèque',
      'avocat', 'goyave', 'banane', 'plantain', 'fruit', 'oignon', 'aubergine',
      'concombre', 'courge'], FontAwesomeIcons.appleWhole, Color(0xFFDC2626)),
  ];

  static _Family _match(String culture) {
    final c = culture.trim().toLowerCase();
    if (c.isEmpty) return _fallback;
    for (final f in _families) {
      for (final key in f.keys) {
        if (c.contains(key)) return f;
      }
    }
    return _fallback;
  }

  static const _Family _fallback =
      _Family([], FontAwesomeIcons.seedling, Color(0xFF16A34A));

  /// Icône représentant la culture (jamais un emoji).
  static FaIconData iconFor(String culture) => _match(culture).icon;

  /// Couleur d'accent de la culture (icône, texte).
  static Color colorFor(String culture) => _match(culture).color;

  /// Fond doux dérivé de la couleur d'accent.
  static Color tintFor(String culture) =>
      Color.alphaBlend(_match(culture).color.withOpacity(0.14), Colors.white);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tintFor(culture),
        borderRadius: borderRadius ?? BorderRadius.circular(size / 2),
      ),
      child: FaIcon(
        iconFor(culture),
        size: size * 0.44,
        color: colorFor(culture),
      ),
    );
  }
}

class _Family {
  final List<String> keys;
  final FaIconData icon;
  final Color color;
  const _Family(this.keys, this.icon, this.color);
}
