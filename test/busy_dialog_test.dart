import 'dart:async';

import 'package:afrotok/widgets/busy_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('l\'attente reste affichée jusqu\'à la réponse, montre le pourcentage, puis disparaît (réussite ou échec)', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) {
      context = c;
      return const Text('page');
    }))));

    final done = Completer<int>();
    late BusyUpdate update;
    final result = withBusyDialog<int>(context, 'Envoi…', (u) {
      update = u;
      return done.future;
    });
    await tester.pump();
    expect(find.text('Envoi…'), findsOneWidget);
    update('Envoi…', 0.42);
    await tester.pump();
    expect(find.text('Envoi… 42 %'), findsOneWidget);
    await tester.tapAt(const Offset(5, 5)); // toucher à côté ne ferme pas
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    done.complete(7);
    await tester.pump();
    expect(await result, 7);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('page'), findsOneWidget);

    Object? error;
    final failing = Completer<void>();
    withBusyDialog<void>(context, 'Publication…', (_) => failing.future).catchError((Object e) => error = e);
    await tester.pump();
    failing.completeError('refus');
    await tester.pump();
    expect(error, 'refus');
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('un long envoi peut être masqué sans être interrompu ni fermer la page', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(builder: (c) {
      context = c;
      return const Text('page');
    }))));
    final done = Completer<String>();
    final result = withBusyDialog<String>(context, 'Envoi…', (_) => done.future, hideLabel: 'Masquer');
    await tester.pump();
    await tester.tap(find.text('Masquer'));
    await tester.pumpAndSettle();
    expect(find.text('Envoi…'), findsNothing);
    done.complete('ok');
    await tester.pump();
    expect(await result, 'ok');
    expect(find.text('page'), findsOneWidget);
  });
}
