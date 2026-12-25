import 'dart:io';

import 'package:afrotok/services/api/posts_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('un fichier déjà accepté par l\'API (mp4, jpg, png) n\'est pas converti', () async {
    for (final n in ['a.mp4', 'b.JPG', 'c.png', 'd.webp']) {
      final f = File(n);
      expect((await UploadsApi.normalizeForPost(f)).path, f.path);
    }
  });

  test('un format d\'iPhone dont la conversion échoue reste tel quel (l\'API dira le format refusé)', () async {
    final f = File('introuvable.mov');
    expect((await UploadsApi.normalizeForPost(f)).path, f.path);
  });

  test('les types des formats d\'iPhone sont connus pour les fichiers payants', () {
    expect(UploadsApi.contentTypeFor('x.mov'), 'video/quicktime');
    expect(UploadsApi.contentTypeFor('x.heic'), 'application/octet-stream');
  });
}
