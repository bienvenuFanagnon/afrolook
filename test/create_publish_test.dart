import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/pages/create/create_publish_page.dart';
import 'package:afrotok/pages/create/create_result.dart';
import 'package:afrotok/services/post_source_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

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
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  tearDown(() {
    PostSourceLink.clear();
    PostVoiceLink.clear();
  });

  testWidgets('formulaire unique : aperçu, description, type, pays et Publier ; la publication part avec les valeurs choisies', (tester) async {
    String? sent;
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.audio, audioSeconds: 48, me: _user(), publish: (d, t, c) async => sent = '$d|$t|${c.join(',')}')));
    expect(find.text('Nouveau post'), findsOneWidget);
    expect(find.byKey(const ValueKey('publish_preview')), findsOneWidget);
    expect(find.text('0:48'), findsOneWidget);
    expect(find.text('Type de publication'), findsOneWidget);
    expect(find.text('Pays'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('publish_desc')), 'Ma voix du jour');
    await tester.tap(find.byKey(const ValueKey('field_type')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('type_SPORT')));
    await tester.pumpAndSettle();
    // contrôle IA (04/12/2026) : la confirmation est obligatoire avant « Publier »
    await tester.dragUntilVisible(find.byKey(const ValueKey('publish_rules_ack')), find.byType(ListView).first, const Offset(0, -250));
    await tester.ensureVisible(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('publish_go')));
    await tester.pumpAndSettle();
    expect(sent, 'Ma voix du jour|SPORT|TG');
    expect(tester.takeException(), isNull);
  });

  testWidgets('un texte vide n\'est pas publié ; la mention « Fait sur Afrolook » et la voix modifiée s\'affichent dans la note', (tester) async {
    tall(tester);
    PostSourceLink.set(PostSourceLink.edited);
    PostVoiceLink.set('deep');
    var calls = 0;
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.text, me: _user(), publish: (d, t, c) async => calls++)));
    expect(find.byKey(const ValueKey('publish_preview')), findsNothing);
    expect(find.byKey(const ValueKey('original_badge')), findsOneWidget);
    expect(find.textContaining('Voix modifiée'), findsOneWidget);
    // contrôle IA (04/12/2026) : la confirmation est obligatoire avant « Publier »
    await tester.dragUntilVisible(find.byKey(const ValueKey('publish_rules_ack')), find.byType(ListView).first, const Offset(0, -250));
    await tester.ensureVisible(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('publish_go')));
    await tester.pump();
    expect(calls, 0);
    await tester.enterText(find.byKey(const ValueKey('publish_desc')), 'Bonjour');
    await tester.tap(find.byKey(const ValueKey('publish_go')));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('plan gratuit : 1 seul pays ; thème sombre sans débordement', (tester) async {
    expect(createLimitsFor(_user()).countries, 1);
    expect(createLimitsFor(_user()).chars, 300);
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.video, me: _user(), publish: (d, t, c) async {}), b: Brightness.dark));
    await tester.tap(find.byKey(const ValueKey('field_countries')));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 pays en version gratuite'), findsOneWidget);
    expect(find.byKey(const ValueKey('countries_all')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('l’option « Post monétisé » est dans le formulaire final : désactivée par défaut, activable, absente pour un Défi', (tester) async {
    tall(tester);
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.text, me: _user(), publish: (d, t, c) async {})));
    expect(find.byKey(const ValueKey('field_monetized')), findsOneWidget);
    expect(find.textContaining('Désactivé : ce post n\'est pas monétisé'), findsOneWidget);
    final sw = find.descendant(of: find.byKey(const ValueKey('field_monetized')), matching: find.byType(Switch));
    await tester.ensureVisible(sw);
    await tester.tap(sw);
    await tester.pumpAndSettle();
    expect(find.textContaining('Activé : ce post est monétisé'), findsOneWidget);

    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.text, me: _user(), defiPostId: 'defi1', publish: (d, t, c) async {})));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('field_monetized')), findsNothing);
  });

  testWidgets('le type « Défi 🏆 » est proposé : il affiche les réglages du défi, retire la monétisation et exige la configuration avant de publier', (tester) async {
    tall(tester);
    var calls = 0;
    await tester.pumpWidget(_host(CreatePublishPage(kind: CreatePostKind.audio, audioSeconds: 20, me: _user(), publish: (d, t, c) async => calls++)));
    expect(find.byKey(const ValueKey('field_monetized')), findsOneWidget);
    expect(find.byKey(const ValueKey('defi_config')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('field_type')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('type_DEFI')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('type_DEFI')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('defi_config')), findsOneWidget);
    expect(find.byKey(const ValueKey('field_monetized')), findsNothing);   // un défi n'est jamais monétisé
    // contrôle IA (04/12/2026) : la confirmation est obligatoire avant « Publier »
    await tester.dragUntilVisible(find.byKey(const ValueKey('publish_rules_ack')), find.byType(ListView).first, const Offset(0, -250));
    await tester.ensureVisible(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('publish_rules_ack')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('publish_go')));
    await tester.pumpAndSettle();
    expect(find.text('Complète la configuration du défi (date de fin et cagnotte).'), findsOneWidget);   // rien n'est publié sans la cagnotte et la date de fin
    expect(calls, 0);
    expect(tester.takeException(), isNull);
  });
}
