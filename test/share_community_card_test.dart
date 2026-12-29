import 'package:afrotok/pages/share/share_community_card.dart';
import 'package:afrotok/services/share/share_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // la page « Travaille et gagne de l'argent » restait vide : une rangée de chiffres étirée dans une colonne sans hauteur faisait échouer toute la mise en page
  testWidgets('le bloc communauté s\'affiche dans une liste, avec chiffres, trois meilleurs partageurs et deux boutons, sans erreur de mise en page', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final community = ShareCommunity({'sharers': 292, 'audience': 26505, 'invested_fcfa': 291300});
    final board = ShareLeaderboard({
      'top': [
        for (var i = 1; i <= 3; i++) {'rank': i, 'username': 'Awa$i', 'country': 'TG', 'visits': 120 * i, 'fcfa': 1500.0 / i},
      ],
    });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [ShareCommunityCard(initialCommunity: community, initialBoard: board)]))));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Share and earn'), findsNothing);
    expect(find.text('Become an advertiser'), findsOneWidget);
    expect(find.text('Become a sharer'), findsOneWidget);
    expect(find.text('Awa1'), findsOneWidget);
  });
}
