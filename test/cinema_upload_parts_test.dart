import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:afrotok/services/api/cinema_api.dart';

/// Envoi de la vidéo par morceaux (23/12/2026) : le morceau part en entier avec la bonne longueur et rend son ETag ; une panne passagère est réessayée toute seule ;
/// l'annulation arrête l'envoi ; le pourcentage suit les octets réellement partis.
void main() {
  late HttpServer server;
  late Directory dir;
  late File file;
  final received = <int>[];
  var failFirst = 0;
  var calls = 0;

  setUp(() async {
    received.clear();
    calls = 0;
    failFirst = 0;
    dir = await Directory.systemTemp.createTemp('upload_parts');
    file = File('${dir.path}/video.bin')..writeAsBytesSync(Uint8List.fromList([for (var i = 0; i < 1000000; i++) i % 251]));
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      calls++;
      final bytes = <int>[];
      await for (final c in req) {
        bytes.addAll(c);
      }
      if (failFirst > 0) {
        failFirst--;
        req.response.statusCode = 500;
        await req.response.close();
        return;
      }
      received
        ..clear()
        ..addAll(bytes);
      req.response.headers.set('etag', '"etag-${bytes.length}"');
      await req.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  String url() => 'http://127.0.0.1:${server.port}/part?partNumber=2';

  test('un morceau du milieu du fichier part en entier, avec son ETag, et le pourcentage monte jusqu\'à ce morceau', () async {
    final seen = <double>[];
    final etag = await CinemaApi.debugPutPart(url(), file.path, 300000, 400000, total: 1000000, onProgress: (p) => seen.add(p.fraction));
    expect(etag, '"etag-400000"');
    expect(received.length, 400000);
    final all = file.readAsBytesSync();
    expect(received, all.sublist(300000, 700000)); // exactement les octets 300 000 à 700 000
    expect(seen.last, closeTo(0.4, 0.001)); // 400 000 octets partis sur 1 000 000
    expect(seen.every((f) => f <= 0.99), isTrue);
  });

  test('une panne du stockage (500) est réessayée toute seule puis réussit, sans compter les octets deux fois', () async {
    failFirst = 1;
    final seen = <double>[];
    final etag = await CinemaApi.debugPutPart(url(), file.path, 0, 200000, total: 200000, onProgress: (p) => seen.add(p.fraction));
    expect(etag, '"etag-200000"');
    expect(calls, 2);
    expect(seen.last, lessThanOrEqualTo(0.99));
    expect(seen.last, closeTo(0.99, 0.011)); // 100 % des octets (plafonné à 99 % jusqu'à la fin de l'assemblage)
  }, timeout: const Timeout(Duration(seconds: 30)));

  test('l\'annulation arrête l\'envoi', () async {
    final cancel = UploadCancel()..cancel();
    expect(CinemaApi.debugPutPart(url(), file.path, 0, 100000, total: 100000, cancel: cancel), throwsA(isA<UploadCancelled>()));
  });
}
