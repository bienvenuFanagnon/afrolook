import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/pages/cinema/cinema_channel_page.dart';
import 'package:afrotok/pages/cinema/cinema_excerpt_page.dart';
import 'package:afrotok/pages/cinema/cinema_player_page.dart';
import 'package:afrotok/pages/cinema/cinema_title_page.dart';
import 'package:afrotok/theme/app_theme.dart';
import 'package:afrotok/widgets/cinema_post_cta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Extrait vidéo du Cinéma (20/12/2026) : choix de la fenêtre de 15 s et publication avec son bouton « Voir ».
void main() {
  Widget app(Widget child) => MaterialApp(theme: AppTheme.light, home: Scaffold(body: Center(child: SizedBox(width: 360, child: child))));

  testWidgets('la fenêtre avance à la seconde près, sans sortir de la vidéo, et la partie choisie est relue', (t) async {
    var start = 0;
    var replays = 0;
    var shared = 0;
    await t.pumpWidget(app(StatefulBuilder(
      builder: (_, set) => ExcerptPicker(start: start, maxStart: 105, onChanged: (s) => set(() => start = s), onChosen: () => replays++, onShare: () => shared++),
    )));
    expect(find.text('0:00 – 0:15'), findsOneWidget);
    await t.tap(find.text('+5 s'));
    await t.pump();
    await t.tap(find.text('+1 s'));
    await t.pump();
    expect(find.text('0:06 – 0:21'), findsOneWidget);
    expect(replays, 2);
    // glisser au bout de la ligne de temps : la fenêtre s'arrête à la fin
    await t.drag(find.byKey(const Key('excerpt-timeline')), const Offset(500, 0));
    await t.pump();
    expect(start, 105);
    expect(find.text('1:45 – 2:00'), findsOneWidget);
    await t.tap(find.text('Share this clip'));
    expect(shared, 1);
  });

  testWidgets('épisode payant : pas de ligne de temps, seulement les secondes offertes', (t) async {
    await t.pumpWidget(app(ExcerptPicker(start: 0, maxStart: 0, onChanged: (_) {}, onChosen: () {}, onShare: () {})));
    expect(find.byKey(const Key('excerpt-timeline')), findsNothing);
    expect(find.textContaining('first 15 free seconds'), findsOneWidget);
    expect(find.text('Share this clip'), findsOneWidget);
  });

  testWidgets('publication : libellé « Extrait » et bouton selon le lien ; rien sur les autres publications', (t) async {
    Post post(String? link, {String type = 'VIDEO'}) => Post(id: 'p', dataType: type, urlLink: link);
    await t.pumpWidget(app(Column(children: [CinemaPostCta(post: post('https://afrolookmedia.com/share/episode/e1'))])));
    expect(find.text('Cartoon Cinema · Clip'), findsOneWidget);
    expect(find.text('Watch the episode'), findsOneWidget);
    await t.pumpWidget(app(Column(children: [CinemaPostCta(post: post('https://afrolookmedia.com/share/serie/trio', type: 'IMAGE'))])));
    expect(find.text('Cartoon Cinema · Clip'), findsNothing);
    expect(find.text('Watch the series'), findsOneWidget);
    await t.pumpWidget(app(Column(children: [CinemaPostCta(post: post('https://exemple.com/article'))])));
    expect(find.byType(FilledButton), findsNothing);
  });

  test('notification d\'un partage : droit à la vidéo, sauf avis de contrôle et publications ordinaires', () {
    const link = 'https://afrolookmedia.com/share/episode/e1';
    expect(cinemaPageForNotification(link, 'NEWPOST'), isA<CinemaPlayerPage>());
    expect(cinemaPageForNotification('https://afrolookmedia.com/share/serie/trio'), isA<CinemaTitlePage>());
    expect(cinemaPageForNotification(link, 'POST_REFUSED'), isNull);
    expect(cinemaPageForNotification('https://exemple.com/article', 'NEWPOST'), isNull);
  });
}
