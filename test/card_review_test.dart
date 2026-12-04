import 'dart:typed_data';

import 'package:afrotok/pages/cards/card_service.dart';
import 'package:afrotok/pages/cards/card_studio_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Carte : écran « Aperçu et prix » (maquette du parcours de création, 04/12/2026), en clair et en sombre.
Widget _host(Widget child, Brightness b) => MaterialApp(
      theme: ThemeData(brightness: b),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    );

// image PNG d'un pixel
final _png = Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00, 0x0D, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0xF8, 0xCF, 0xC0, 0x00,
  0x00, 0x03, 0x01, 0x01, 0x00, 0xC9, 0xFE, 0x92, 0xEF, 0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

void main() {
  for (final b in [Brightness.light, Brightness.dark]) {
    testWidgets('aperçu et prix ($b) : la carte, le quota du mois, le prix, puis Continuer', (tester) async {
      bool? result;
      await tester.pumpWidget(_host(Builder(builder: (context) => Scaffold(body: Center(child: TextButton(
        onPressed: () async => result = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => CardReviewPage(image: _png, quotaLine: '2 restantes', cost: const CardCost('coins', 10), pro: true))),
        child: const Text('ouvrir'),
      )))), b));
      await tester.tap(find.text('ouvrir'));
      await tester.pumpAndSettle();
      expect(find.text('Ta carte'), findsOneWidget);
      expect(find.text('2 restantes'), findsOneWidget);
      expect(find.text('10 🪙'), findsOneWidget);
      expect(find.text('Style Pro'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('card_review_continue')));
      await tester.pumpAndSettle();
      expect(result, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('aperçu et prix : une carte gratuite indique pourquoi', (tester) async {
    await tester.pumpWidget(_host(CardReviewPage(image: _png, quotaLine: '1 carte d\'essai offerte', cost: const CardCost('trial', 0), pro: false), Brightness.light));
    await tester.pumpAndSettle();
    expect(find.text('Gratuit'), findsOneWidget);
    expect(find.text('Carte d\'essai offerte'), findsOneWidget);
    expect(find.text('Style Pro'), findsNothing);
  });
}
