import 'package:afrotok/l10n/tr.dart';
import 'package:afrotok/services/greeting_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('fenêtres de vœux : Noël le 25, fin d\'année le 31, Nouvel An le 1er janvier, rien le reste du temps', () {
    String? id(DateTime d) => GreetingService.current(d)?.id;
    expect(id(DateTime(2026, 12, 24, 23, 59)), isNull);
    expect(id(DateTime(2026, 12, 25, 8)), 'noel2026');
    expect(id(DateTime(2026, 12, 26)), isNull);
    expect(id(DateTime(2026, 12, 30)), isNull);
    expect(id(DateTime(2026, 12, 31, 20)), 'merci2026');
    expect(id(DateTime(2027, 1, 1, 0, 1)), 'an2027');
    expect(id(DateTime(2027, 1, 2)), isNull);
  });

  test('le choix du message est stable par compte et varie d\'un compte à l\'autre', () {
    final o = GreetingService.occasions.firstWhere((e) => e.id == 'merci2026');
    int p(String uid) => GreetingService.pick('${uid}_${o.id}', o.messageKeys.length);
    expect(p('abc'), p('abc'));
    final differents = {for (var i = 0; i < 60; i++) p('user$i')};
    expect(differents.length, greaterThan(5)); // plusieurs textes différents sur 10
    expect(differents.every((i) => i >= 0 && i < o.messageKeys.length), isTrue);
  });

  test('chaque texte de vœux a une traduction dans les 7 langues', () {
    for (final o in GreetingService.occasions) {
      for (final k in [o.eyebrowKey, o.titleKey, o.titleNameKey, ...o.messageKeys]) {
        for (final lang in ['en', 'es', 'pt', 'de', 'ar', 'zh', 'sw']) {
          expect(trFor(lang, k), isNot(k), reason: '$lang manque pour "$k"');
        }
      }
    }
    expect(trFor('en', 'Joyeux Noël, {nom} !', {'nom': 'Awa'}), 'Merry Christmas, Awa!');
  });

  testWidgets('fenêtre obligatoire 5 s : bloquée, puis « Continuer », « vu » seulement après les 5 s, une seule fois', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 25, 10);
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) { ctx = c; return const Scaffold(); })));

    // 1) ouverture, puis fermeture impossible avant 5 s
    final fut = GreetingService.showIfDue(ctx, userId: 'u1', firstName: 'Awa Koffi', now: now);
    await tester.pump(); await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Merry Christmas, Awa!'), findsOneWidget); // langue des tests = anglais
    expect(find.text('Continue'), findsNothing);
    await tester.tap(find.byType(ModalBarrier).last, warnIfMissed: false);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Merry Christmas, Awa!'), findsOneWidget); // toujours là
    expect(await GreetingService.alreadySeen(GreetingService.current(now)!, 'u1'), isFalse);

    // 2) après 5 s : bouton, et « vu » enregistré
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Continue'), findsOneWidget);
    expect(await GreetingService.alreadySeen(GreetingService.current(now)!, 'u1'), isTrue);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await fut;
    expect(find.text('Merry Christmas, Awa!'), findsNothing);

    // 3) une seule fois : pas de réouverture
    final fut2 = GreetingService.showIfDue(ctx, userId: 'u1', firstName: 'Awa', now: now);
    await tester.pumpAndSettle();
    await fut2;
    expect(find.text('Merry Christmas, Awa!'), findsNothing);

    // 4) un autre compte la voit
    GreetingService.showIfDue(ctx, userId: 'u2', firstName: '', now: now);
    await tester.pump(); await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Merry Christmas!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  });

  testWidgets('quitter avant la fin des 5 s : la fenêtre n\'est pas comptée comme vue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final now = DateTime(2026, 12, 31, 12);
    late BuildContext ctx;
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (c) { ctx = c; return const Scaffold(); })));
    GreetingService.showIfDue(ctx, userId: 'u9', now: now);
    await tester.pump(); await tester.pump(const Duration(seconds: 3));
    expect(await GreetingService.alreadySeen(GreetingService.current(now)!, 'u9'), isFalse);
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  });
}
