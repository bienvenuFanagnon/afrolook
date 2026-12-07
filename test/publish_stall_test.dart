import 'dart:async';
import 'dart:typed_data';

import 'package:afrolook_api_client/afrolook_api_client.dart';
import 'package:afrotok/services/api/audit_errors.dart';
import 'package:afrotok/services/api/posts_api.dart';
import 'package:afrotok/services/media_shrink.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// Faux R2 : lit le corps bloc par bloc, et peut ne plus rien lire après [freezeAfter] blocs (réseau figé).
class _FakeR2 implements HttpClientAdapter {
  _FakeR2({this.freezeAfter});
  final int? freezeAfter;
  int received = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    var blocks = 0;
    await for (final chunk in requestStream!) {
      received += chunk.length;
      if (++blocks == freezeAfter) await Completer<void>().future;
    }
    return ResponseBody.fromString('', 200);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final bytes = Uint8List(UploadsApi.chunkSize * 4 + 10);

  test('le fichier part par blocs et le pourcentage monte pas à pas jusqu’à 100 %', () async {
    final r2 = _FakeR2();
    final seen = <double>[];
    final code = await UploadsApi.putSigned(Dio()..httpClientAdapter = r2, 'https://r2.test/f', {'Content-Type': 'video/mp4'}, bytes, onProgress: seen.add);
    expect(code, 200);
    expect(r2.received, bytes.length);
    expect(seen.length, 5);
    expect(seen.first, lessThan(0.3));
    expect(seen.last, 1);
    expect([...seen]..sort(), seen);
  });

  test('envoi figé : arrêté avec un message clair, traduit pour la personne', () async {
    final call = UploadsApi.putSigned(Dio()..httpClientAdapter = _FakeR2(freezeAfter: 2), 'https://r2.test/f', const {}, bytes, stall: const Duration(milliseconds: 80));
    await expectLater(call, throwsA(isA<ApiException>().having((e) => e.code, 'code', 'upload_stalled')));
    expect(AuditErrors.known(ApiException(status: 0, code: 'upload_stalled', message: 'x')), isNotNull);
  });

  Future<String?> run({required Future<String> Function(void Function(double) tick) task, required List<String> log}) {
    late void Function(double) tick;
    return MediaShrink.watched<String>(
      start: () => task(tick),
      listen: (t) {
        tick = t;
        return () => log.add('desabonne');
      },
      cancel: () async => log.add('annule'),
      onProgress: (v) => log.add('$v'),
      stall: const Duration(milliseconds: 100),
      max: const Duration(milliseconds: 600),
    );
  }

  test('compression qui avance : résultat rendu, rien n’est annulé', () async {
    final log = <String>[];
    final out = await run(
      log: log,
      task: (tick) async {
        for (final v in [0.3, 0.6, 1.0]) {
          await Future<void>.delayed(const Duration(milliseconds: 60)); // plus long au total que le délai d'immobilité
          tick(v);
        }
        return 'ok';
      },
    );
    expect(out, 'ok');
    expect(log, ['0.3', '0.6', '1.0', 'desabonne']);
  });

  test('compression figée : annulée et abandonnée (l’original sera envoyé)', () async {
    final log = <String>[];
    final out = await run(
      log: log,
      task: (tick) {
        tick(0.2);
        return Completer<String>().future;
      },
    );
    expect(out, isNull);
    expect(log, ['0.2', 'annule', 'desabonne']);
  });

  test('avancement qui répète la même valeur : considéré comme figé', () async {
    final log = <String>[];
    Timer? timer;
    final out = await run(
      log: log,
      task: (tick) {
        timer = Timer.periodic(const Duration(milliseconds: 30), (_) => tick(0.4));
        return Completer<String>().future;
      },
    );
    timer?.cancel();
    expect(out, isNull);
    expect(log.where((e) => e == 'annule').length, 1);
  });
}
