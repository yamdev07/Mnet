import 'package:flutter/material.dart';

/// Contraint la largeur du contenu et le centre : l'app est pensée pour le
/// mobile, mais elle est aussi servie en web responsive — sans cela, les
/// cartes s'étirent sur toute la largeur d'un écran d'ordinateur.
class ContentWidth extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ContentWidth({super.key, required this.child, this.maxWidth = 620});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
