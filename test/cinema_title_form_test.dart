import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:afrotok/l10n/tr.dart';
import 'package:afrotok/pages/cinema/cinema_title_form_page.dart';

/// Page de création d'une série ou d'un film (23/12/2026) : une vraie page lisible sur un petit téléphone, sans lien à coller ni « à la une »,
/// genre et public en listes, bouton Enregistrer toujours visible.
Widget _app(Widget home) => MaterialApp(theme: ThemeData(brightness: Brightness.dark), home: home);

/// Le test tourne en anglais (langue par défaut de MaterialApp) : les textes attendus passent par le même dictionnaire que l'écran.
String _t(String fr) => trFor('en', fr);

void main() {
  testWidgets('créateur : titre, résumé, genre en liste et affiche ; ni lien, ni « à la une », ni public', (tester) async {
    tester.view.physicalSize = const Size(320 * 2, 480 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const CinemaTitleFormPage(creator: true)));
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsOneWidget); // une vraie page, pas une fenêtre du bas
    expect(find.text(_t('Nouvelle série ou nouveau film')), findsOneWidget);
    expect(find.text(_t('Genre')), findsOneWidget);
    expect(find.textContaining('Lien de'), findsNothing);
    expect(find.textContaining('une de l\'accueil'), findsNothing);
    expect(find.text(_t('Public')), findsNothing); // l'espace créateur n'a pas ce champ
    await tester.scrollUntilVisible(find.text(_t('Choisir l\'affiche')), 200, scrollable: find.byType(Scrollable).first); // l'affiche est atteignable en défilant
    expect(find.text(_t('Choisir l\'affiche')), findsOneWidget);
    expect(find.text(_t('Créer')), findsOneWidget);
    expect(tester.takeException(), isNull); // pas de débordement sur 320 x 480

    // la liste des genres s'ouvre et propose tous les genres
    await tester.tap(find.text(_t('Genre')));
    await tester.pumpAndSettle();
    expect(find.text(_t('Comédie')), findsWidgets);
    expect(find.text(_t('Aventure')), findsWidgets);
    await tester.tap(find.text(_t('Comédie')).last);
    await tester.pumpAndSettle();
    expect(find.text(_t('Comédie')), findsOneWidget);

    // sans titre ni affiche : message dans la page, rien n'est envoyé
    await tester.tap(find.text(_t('Créer')));
    await tester.pumpAndSettle();
    expect(find.text(_t('Donnez un titre.')), findsOneWidget);
  });

  testWidgets('équipe : public en liste ; un genre saisi à la main avant est retrouvé dans la liste', (tester) async {
    tester.view.physicalSize = const Size(360 * 2, 640 * 2);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app(const CinemaTitleFormPage(title: {'id': 'x', 'title': 'Mami Wata', 'genre': 'aventure', 'age_rating': 'Tous publics', 'kind': 'series', 'poster_url': 'https://exemple.test/a.jpg'})));
    await tester.pumpAndSettle();

    expect(find.text(_t('Modifier')), findsOneWidget);
    expect(find.text(_t('Public')), findsOneWidget);
    expect(find.text(_t('Aventure')), findsOneWidget); // « aventure » (saisi à la main) → « Aventure » de la liste
    expect(find.text(_t('Enregistrer')), findsOneWidget);
    expect(find.textContaining('Lien de'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
