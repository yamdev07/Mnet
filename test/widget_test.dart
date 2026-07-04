import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agriculture_marketplace/main.dart';

void main() {
  testWidgets('L\'application Mnet se lance', (WidgetTester tester) async {
    await tester.pumpWidget(const MnetApp());

    // Vérifie que l'app se lance et affiche l'écran de connexion.
    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Mnet'), findsWidgets);
  });
}
