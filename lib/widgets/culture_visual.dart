import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Visuel léger d'une culture : emoji + teinte de fond, en attendant les
/// photos (upload en lot L2). Aucun asset à embarquer.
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

  static const Map<String, String> _emojis = {
    'tomate': '🍅', 'piment': '🌶️', 'oignon': '🧅', 'carotte': '🥕',
    'gombo': '🫑', 'salade': '🥬', 'ananas': '🍍', 'mangue': '🥭',
    'banane': '🍌', 'papaye': '🍈', 'orange': '🍊', 'maïs': '🌽',
    'mais': '🌽', 'riz': '🍚', 'manioc': '🍠', 'igname': '🍠', 'soja': '🫘',
    'haricot': '🫘', 'poulet': '🐔', 'œufs': '🥚', 'oeufs': '🥚',
    'poisson': '🐟', 'miel': '🍯', 'avocat': '🥑', 'arachide': '🥜',
    'pastèque': '🍉', 'citron': '🍋', 'coco': '🥥', 'noix de coco': '🥥',
    'lait': '🥛', 'fromage': '🧀', 'bœuf': '🐄', 'mouton': '🐑',
    'chèvre': '🐐', 'porc': '🐖', 'aubergine': '🍆', 'concombre': '🥒',
    'pomme de terre': '🥔', 'patate': '🍠', 'cacao': '🍫', 'café': '☕',
  };

  static const List<Color> _tints = [
    Color(0xFFDCFCE7), Color(0xFFFEF3C7), Color(0xFFFEE2E2), Color(0xFFDBEAFE),
    Color(0xFFF3E8FF), Color(0xFFFFEDD5), Color(0xFFCCFBF1), Color(0xFFFCE7F3),
  ];

  static String emojiFor(String culture) {
    final c = culture.trim().toLowerCase();
    if (_emojis.containsKey(c)) return _emojis[c]!;
    for (final e in _emojis.entries) {
      if (c.contains(e.key)) return e.value;
    }
    return '🌱';
  }

  static Color tintFor(String culture) {
    final c = culture.trim().toLowerCase();
    if (c.isEmpty) return AppColors.primaryLight;
    return _tints[c.codeUnits.fold(0, (a, b) => a + b) % _tints.length];
  }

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
      child: Text(
        emojiFor(culture),
        style: TextStyle(fontSize: size * 0.5, height: 1),
      ),
    );
  }
}
