import 'package:afrotok/services/share/share_service.dart';
import 'package:afrotok/widgets/share_promo_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  bool show(Duration? since, {Set<String> seen = const {'a'}, List<String> ids = const ['a']}) =>
      SharePromo.shouldShow(now: now, last: since == null ? null : now.subtract(since), seen: seen, ids: ids);

  test('la fenêtre de promotion reste occasionnelle', () {
    expect(show(null), isTrue);
    expect(show(null, ids: []), isFalse);
    expect(show(const Duration(hours: 2), ids: ['b']), isFalse); // jamais deux fois en 6 heures
    expect(show(const Duration(hours: 7), ids: ['b']), isTrue); // nouvelle campagne
    expect(show(const Duration(days: 1)), isFalse); // rien de nouveau
    expect(show(const Duration(days: 3)), isTrue);
  });

  // la langue par défaut des tests est l'anglais : la traduction est vérifiée au passage
  testWidgets('la fenêtre montre les campagnes et leur gain, sans débordement sur un petit écran', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final items = [
      for (var i = 0; i < 3; i++)
        SharePromoItem({'id': '$i', 'brand': 'Boutique Awa', 'title': 'Des pagnes wax de qualité, livrés partout au Togo', 'image': '', 'video': i == 1, 'coins_per_click': 12.5, 'total_sharers': 14}),
    ];
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: SharePromoSheet(items: items)))));
    await tester.pump();
    expect(find.text('Share and earn'), findsOneWidget);
    expect(find.text('Become an advertiser'), findsOneWidget);
    expect(find.text('5 F per valid visit'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('la fenêtre montre les chiffres de la communauté et les deux appels (partager, devenir annonceur) sans débordement', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final items = [SharePromoItem({'id': '1', 'brand': 'Boutique Awa', 'title': 'Des pagnes wax', 'image': '', 'video': false, 'coins_per_click': 12.5, 'total_sharers': 14})];
    final community = ShareCommunity({'sharers': 292, 'audience': 26505, 'invested_fcfa': 291300});
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Align(alignment: Alignment.bottomCenter, child: SharePromoSheet(items: items, community: community)))));
    await tester.pump();
    expect(find.text('Share and earn'), findsOneWidget);
    expect(find.text('Become an advertiser'), findsOneWidget);
    expect(find.text('sharers'), findsOneWidget);
    expect(find.textContaining('291'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
