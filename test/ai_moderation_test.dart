import 'package:afrotok/l10n/tr.dart';
import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/pages/create/create_publish_page.dart';
import 'package:afrotok/pages/create/create_result.dart';
import 'package:afrotok/services/api/notification_text.dart';
import 'package:afrotok/services/api/post_mapper.dart';
import 'package:afrotok/services/api/posts_api.dart';
import 'package:afrotok/services/post_source_link.dart';
import 'package:afrotok/widgets/original_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

/// Contrôle IA des publications (04/12/2026), côté application : liste des contrôles, confirmation obligatoire (ici seulement),
/// mention « Généré par IA », publication en vérification, notifications.
Widget _host(Widget child, {Brightness b = Brightness.light}) => MaterialApp(
      theme: ThemeData(brightness: b),
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: child,
    );

UserData _user() => UserData()..countryData = {'countryCode': 'TG'};

void main() {
  void tall(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  tearDown(PostAiLink.clear);

  testWidgets('page finale : la liste des contrôles est affichée et Publier reste inactif tant que la confirmation n\'est pas cochée', (tester) async {
    tall(tester);
    var calls = 0;
    (bool, bool)? sent;
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.text, me: _user(), publish: (d, t, c) async {
      calls++;
      sent = PostAiLink.take();   // ce que PostsApi.create enverra : (ai_generated, rules_ack)
    })));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('publish_ai_checks')), findsOneWidget);
    expect(find.text('Chaque contenu est analysé et vérifié par nos agents IA pour détecter :'), findsOneWidget);
    for (final k in kAiRuleKeys) {
      expect(find.text(kAiRuleLabels[k]!), findsOneWidget);
    }
    await tester.enterText(find.byKey(const ValueKey('publish_desc')), 'Bonjour');
    final go = find.byKey(const ValueKey('publish_go'));
    expect(tester.widget<FilledButton>(go).onPressed, isNull);   // inactif
    await tester.tap(go);
    await tester.pump();
    expect(calls, 0);

    await tester.tap(find.byKey(const ValueKey('publish_ai_generated')));
    await tester.tap(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pump();
    expect(tester.widget<FilledButton>(go).onPressed, isNotNull);
    await tester.tap(go);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(sent, (true, true));
    expect(PostAiLink.take(), isNull);   // jamais reporté sur une autre publication
    expect(tester.takeException(), isNull);
  });

  testWidgets('page finale en thème sombre : le bloc et les cases s\'affichent sans débordement', (tester) async {
    tall(tester);
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.video, me: _user(), publish: (d, t, c) async {}), b: Brightness.dark));
    await tester.pumpAndSettle();
    expect(find.text('Je confirme que ma publication ne contient aucun de ces éléments.'), findsOneWidget);
    expect(find.text('Ce contenu est généré par IA'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('l\'API rend ai_generated : il est lu dans le modèle', () {
    expect(postFromApi({'id': 'p1', 'ai_generated': true}).aiGenerated, isTrue);
    expect(postFromApi({'id': 'p2'}).aiGenerated, isFalse);
  });

  test('bandeau « en cours de vérification » : seulement pour l\'auteur d\'une publication retenue', () {
    expect(PostReviewBanner.show('review', 'u1', 'u1'), isTrue);
    expect(PostReviewBanner.show('review', 'u1', 'u2'), isFalse);
    expect(PostReviewBanner.show('validated', 'u1', 'u1'), isFalse);
    expect(PostReviewBanner.show('review', null, null), isFalse);
  });

  testWidgets('étiquette « Généré par IA » et bandeau, en clair et en sombre', (tester) async {
    for (final b in [Brightness.light, Brightness.dark]) {
      await tester.pumpWidget(_host(const Scaffold(body: Column(children: [AiGeneratedBadge(), AiGeneratedBadge(onVideo: true), PostReviewBanner()])), b: b));
      expect(find.text('Généré par IA'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('post_review_banner')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  test('notifications : textes de la personne (dont le motif du refus) et de l\'équipe, rangées et traduites', () {
    expect(NotificationText.newTypes, containsAll(['POST_REVIEW', 'POST_APPROVED', 'POST_REFUSED', 'STAFF_MODERATION']));
    expect(NotificationText.sentence('POST_REVIEW'), contains('en cours de vérification'));
    expect(NotificationText.sentence('POST_APPROVED'), contains('approuvée'));
    expect(NotificationText.sentence('POST_REFUSED', body: 'Nudité'), 'Votre publication a été refusée : Nudité');
    expect(NotificationText.sentence('POST_REFUSED'), 'Votre publication a été refusée.');
    expect(NotificationText.sentence('STAFF_MODERATION', body: 'violence'), contains('retenue par le contrôle IA'));
    expect(NotificationText.groupTypes['À traiter (équipe)'], contains('STAFF_MODERATION'));
    expect(NotificationText.look('POST_REFUSED'), isNotNull);
    expect(trFor('en', 'Généré par IA'), 'AI-generated');
    expect(trFor('pt', 'Je confirme que ma publication ne contient aucun de ces éléments.'), startsWith('Confirmo'));
    for (final l in kAiRuleLabels.values) {
      for (final lang in ['en', 'es', 'de', 'ar', 'pt', 'zh', 'sw']) {
        expect(trFor(lang, l), isNot(l), reason: '$lang : $l');
      }
    }
  });
}
