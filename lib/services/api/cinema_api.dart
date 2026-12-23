import 'dart:async';
import 'dart:io' show File, HttpClient, RandomAccessFile;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:afrolook_api_client/afrolook_api_client.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;

import 'api_gateway.dart';
import 'canaux_api.dart';
import 'users_api.dart';

/// Cartoon Cinéma (21/11/2026) : séries et films animés, lecture HLS (une piste son par langue, sous-titres WebVTT), progression,
/// impressions, commentaires courts, visites de la page, notifications ; gestion par l'équipe selon ses droits (`cinema.create`,
/// `cinema.edit`, `cinema.delete`, `cinema.stats`, ou `cinema.manage` pour tout).
class CinemaApi {
  CinemaApi._();

  static ApiClient get _c => ApiGateway.instance.client;

  static Map<String, dynamic> _map(dynamic r) {
    final d = ApiClient.data(r);
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  static List<Map<String, dynamic>> _list(dynamic r) {
    final d = r is Map ? r['data'] : r;
    return (d as List? ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  /// Message en français prêt à afficher.
  static String message(Object e, {String fallback = 'Une erreur est survenue. Réessaie.'}) => CanauxApi.message(e, fallback: fallback);

  // ── Public ──

  static Future<Map<String, dynamic>> home() async => _map(await _c.get('/cinema/home'));

  /// Épisodes sortis que la personne n'a pas encore commencés (pastille du bouton Cinéma).
  static Future<int> unseen() async => ((_map(await _c.get('/cinema/badge'))['unseen']) as num?)?.toInt() ?? 0;

  static Future<Map<String, dynamic>?> teaser() async {
    final r = await _c.get('/cinema/teaser');
    final d = r is Map ? r['data'] : null;
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  static Future<Map<String, dynamic>> title(String id) async => _map(await _c.get('/cinema/titles/$id'));

  static Future<Map<String, dynamic>> episode(String id) async => _map(await _c.get('/cinema/episodes/$id'));

  /// Lecture : `master_url`, `entitled`, `preview_seconds`, `audio` [{lang,label}], `subtitles` [{lang,label,url}], `default_lang`, `my_lang`, `resume_sec`.
  static Future<Map<String, dynamic>> play(String id) async => _map(await _c.get('/cinema/episodes/$id/play'));

  /// Sous le lecteur : `episodes` (la série, `current` = celui en cours), `next` (lancé seul à la fin ; `source` series ou recommendation),
  /// `recommended` (autres titres classés pour la personne, avec `reason` et l'`episode` à regarder).
  static Future<Map<String, dynamic>> upNext(String id) async => _map(await _c.get('/cinema/episodes/$id/next'));

  /// Recherche : `{titles, episodes}` (titre, résumé, genre, nom d'épisode).
  static Future<Map<String, dynamic>> search(String q) async => _map(await _c.get('/cinema/search', query: {'q': q}));

  /// Débloque l'épisode pour 24 h après les pubs regardées (`via: 'ads'`), ou quand aucune pub n'était disponible (`via: 'none'`).
  /// Renvoie la même réponse que [play], avec la lecture complète.
  static Future<Map<String, dynamic>> unlock(String id, {required String via, int ads = 0}) async =>
      _map(await _c.post('/cinema/episodes/$id/unlock', body: {'via': via, 'ads': ads}));

  static Future<Map<String, dynamic>> progress(String id, int positionSec, {int? durationSec, String? lang}) async =>
      _map(await _c.post('/cinema/episodes/$id/progress', body: {'position_sec': positionSec, if (durationSec != null) 'duration_sec': durationSec, if (lang != null) 'lang': lang}));

  static Future<Map<String, dynamic>> react(String id, String kind) async => _map(await _c.put('/cinema/episodes/$id/reaction', body: {'kind': kind}));

  static Future<Map<String, dynamic>> unreact(String id) async => _map(await _c.delete('/cinema/episodes/$id/reaction'));

  static Future<({List<Map<String, dynamic>> items, String? next})> comments(String id, {String? cursor}) async {
    final r = await _c.get('/cinema/episodes/$id/comments', query: {'limit': 20, if (cursor != null) 'cursor': cursor});
    return (items: _list(r), next: r is Map ? r['next_cursor'] as String? : null);
  }

  static Future<Map<String, dynamic>> comment(String id, String body, {String? parentId}) async =>
      _map(await _c.post('/cinema/episodes/$id/comments', body: {'body': body, if (parentId != null) 'parent_id': parentId}));

  static Future<void> deleteComment(String commentId) => _c.delete('/cinema/comments/$commentId');

  static Future<Map<String, dynamic>> likeComment(String commentId, bool like) async =>
      _map(like ? await _c.put('/cinema/comments/$commentId/like') : await _c.delete('/cinema/comments/$commentId/like'));

  static Future<void> reportComment(String commentId, {String? reason}) => _c.post('/cinema/comments/$commentId/report', body: {if (reason != null) 'reason': reason});

  /// Visite de la page (source : nav, feed, notif, menu) ; le temps passé est envoyé ensuite par [visitPing].
  static Future<String?> visit(String source) async => _map(await _c.post('/cinema/visits', body: {'source': source}))['id'] as String?;

  static Future<void> visitPing(String visitId, int seconds) => _c.post('/cinema/visits/$visitId/ping', body: {'seconds': seconds});

  static Future<void> setNotifications(bool on) => on ? _c.put('/cinema/follow') : _c.delete('/cinema/follow');

  // ── Créateurs (19/12/2026) ──

  /// Profil créateur, conditions à accepter et limites d'envoi.
  static Future<Map<String, dynamic>> creator(String lang) async => _map(await _c.get('/cinema/creator', query: {'lang': lang}));

  static Future<Map<String, dynamic>> creatorApply(Map<String, dynamic> body) async => _map(await _c.post('/cinema/creator/apply', body: body));

  static Future<List<Map<String, dynamic>>> creatorTitles() async => _list(await _c.get('/cinema/creator/titles'));

  static Future<Map<String, dynamic>> creatorCreateTitle(Map<String, dynamic> body) async => _map(await _c.post('/cinema/creator/titles', body: body));

  static Future<Map<String, dynamic>> creatorCreateEpisode(String titleId, Map<String, dynamic> body) async => _map(await _c.post('/cinema/creator/titles/$titleId/episodes', body: body));

  static Future<void> creatorDeleteEpisode(String id) => _c.delete('/cinema/creator/episodes/$id');

  /// Envoi de la vidéo d'un épisode (lue par morceaux sur téléphone), puis annonce au serveur.
  static Future<void> creatorUpload(String episodeId, {Uint8List? bytes, String? path, required int size, required String contentType, bool createPost = false, void Function(double)? onProgress}) async {
    final u = _map(await _c.post('/cinema/creator/episodes/$episodeId/upload-url', body: {'content_type': contentType, 'size': size}));
    await _put('${u['upload_url']}', contentType: contentType, bytes: bytes, path: path, size: size, onProgress: onProgress);
    await _c.post('/cinema/creator/episodes/$episodeId/uploaded', body: {'key': u['key'], 'create_post': createPost});
    onProgress?.call(1);
  }

  /// Envoi de la vidéo d'un épisode PAR MORCEAUX (téléphone seulement) : 3 morceaux de 8 Mo à la fois, chacun réessayé tout seul s'il échoue ou se bloque,
  /// vrai pourcentage, vitesse et temps restant dans [onProgress]. [cancel] arrête l'envoi ([UploadCancelled]) et libère ce qui était déjà déposé.
  static Future<void> creatorUploadParts(String episodeId, {required String path, required int size, required String contentType, bool createPost = false, void Function(UploadProgress)? onProgress, UploadCancel? cancel}) async {
    final u = _map(await _c.post('/cinema/creator/episodes/$episodeId/multipart', body: {'content_type': contentType, 'size': size}));
    final partBytes = (u['part_bytes'] as num).toInt();
    final parts = (u['parts'] as List).whereType<Map>().toList();
    final etags = <int, String>{};
    final meter = _UploadMeter(size, onProgress);
    var next = 0;
    var stop = false;
    bool stopped() => stop || cancel?.cancelled == true;
    Future<void> worker() async {
      final raf = await File(path).open();
      try {
        while (!stopped()) {
          final i = next++;
          if (i >= parts.length) return;
          final start = i * partBytes;
          final n = (parts[i]['n'] as num).toInt();
          etags[n] = await _putPart('${parts[i]['url']}', raf, start, math.min(partBytes, size - start), meter, stopped);
        }
      } finally {
        await raf.close();
      }
    }

    try {
      await Future.wait([for (var w = 0; w < math.min(3, parts.length); w++) worker()], eagerError: true);
      if (cancel?.cancelled == true) throw UploadCancelled();
      meter.finish();
      await _c.post('/cinema/creator/episodes/$episodeId/multipart/complete', body: {
        'key': u['key'], 'upload_id': u['upload_id'], 'create_post': createPost,
        'parts': [for (final e in etags.entries) {'n': e.key, 'etag': e.value}],
      });
    } catch (_) {
      stop = true;
      try {
        await _c.post('/cinema/creator/episodes/$episodeId/multipart/abort', body: {'key': u['key'], 'upload_id': u['upload_id']});
      } catch (_) {}
      rethrow;
    } finally {
      meter.dispose();
    }
  }

  /// Pour les tests : envoie UN morceau d'un fichier vers [url] avec le même moteur (réessais, délai de blocage, compteur).
  @visibleForTesting
  static Future<String> debugPutPart(String url, String path, int start, int len, {required int total, void Function(UploadProgress)? onProgress, UploadCancel? cancel}) async {
    final raf = await File(path).open();
    final meter = _UploadMeter(total, onProgress);
    try {
      final etag = await _putPart(url, raf, start, len, meter, () => cancel?.cancelled == true);
      meter.flush();
      return etag;
    } finally {
      meter.dispose();
      await raf.close();
    }
  }

  /// Un morceau : lu et envoyé par tranches de 128 Ko ; chaque tranche doit partir en moins de 45 s (sinon l'envoi est bloqué), 5 essais.
  static Future<String> _putPart(String url, RandomAccessFile raf, int start, int len, _UploadMeter meter, bool Function() stopped) async {
    for (var attempt = 1; attempt <= 5; attempt++) {
      if (stopped()) throw UploadCancelled();
      var sent = 0;
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
      try {
        final req = await client.putUrl(Uri.parse(url));
        req.headers.contentLength = len;
        await raf.setPosition(start);
        var left = len;
        while (left > 0) {
          if (stopped()) {
            req.abort();
            throw UploadCancelled();
          }
          final chunk = await raf.read(math.min(131072, left));
          if (chunk.isEmpty) throw Exception('Fichier illisible.');
          req.add(chunk);
          await req.flush().timeout(const Duration(seconds: 45));
          sent += chunk.length;
          left -= chunk.length;
          meter.add(chunk.length);
        }
        final res = await req.close().timeout(const Duration(seconds: 60));
        await res.drain<void>();
        final etag = res.headers.value('etag');
        if (res.statusCode < 200 || res.statusCode >= 300 || etag == null || etag.isEmpty) throw Exception('Envoi interrompu (${res.statusCode}).');
        return etag;
      } on UploadCancelled {
        meter.add(-sent);
        rethrow;
      } catch (_) {
        meter.add(-sent);   // ce morceau sera renvoyé : ses octets ne comptent plus
        if (attempt == 5) rethrow;
        await Future<void>.delayed(Duration(seconds: 2 * attempt));
      } finally {
        client.close(force: true);
      }
    }
    throw Exception('Envoi interrompu. Vérifiez votre connexion et réessayez.');
  }

  /// Gains Cinéma (null sans profil créateur).
  static Future<Map<String, dynamic>?> creatorEarnings() async {
    final r = await _c.get('/cinema/creator/earnings');
    final d = r is Map ? r['data'] : null;
    return d is Map ? Map<String, dynamic>.from(d) : null;
  }

  static Future<Map<String, dynamic>> creatorCash(int amountXof, String key) async => _map(await _c.post('/cinema/creator/earnings/cash', body: {'amount_xof': amountXof, 'key': key}));

  /// Achat en pièces : `scope` = episode ou season.
  static Future<Map<String, dynamic>> buy(String episodeId, String scope) async => _map(await _c.post('/cinema/episodes/$episodeId/buy', body: {'scope': scope}));

  static Future<void> reportEpisode(String episodeId, String reason) => _c.post('/cinema/episodes/$episodeId/report', body: {'reason': reason});

  static Future<List<Map<String, dynamic>>> adminCreators({String? status}) async => _list(await _c.get('/admin/cinema/creators', query: {if (status != null) 'status': status}));

  static Future<List<Map<String, dynamic>>> adminCreatorEpisodes(String userId) async => _list(await _c.get('/admin/cinema/creators/$userId/episodes'));

  static Future<void> adminDecide(String userId, String decision, {String? reason}) => _c.post('/admin/cinema/creators/$userId/decision', body: {'decision': decision, if (reason != null) 'reason': reason});

  static Future<void> adminBlock(String episodeId, bool blocked, {String? reason}) => _c.post('/admin/cinema/episodes/$episodeId/block', body: {'blocked': blocked, if (reason != null) 'reason': reason});

  static Future<Map<String, dynamic>> adminSettlements() async => _map(await _c.get('/admin/cinema/settlements'));

  static Future<Map<String, dynamic>> adminSettle(String month, int revenueXof, {required bool preview}) async =>
      _map(await _c.post('/admin/cinema/settlements', body: {'month': month, 'revenue_xof': revenueXof, 'preview': preview}));

  /// Page d'un profil qui publie : `{poster, about, titles}`.
  static Future<Map<String, dynamic>> channel(String userId) async => _map(await _c.get('/cinema/channels/$userId'));

  /// « Publier sur Afrolook » : publication sur mon compte qui mène à l'épisode (`episode`) ou à la série (`serie`).
  /// [start] : début (en secondes) de l'extrait vidéo de 15 s joint à la publication ; le serveur découpe la vidéo, d'où le délai long.
  static Future<bool> sharePost(String type, String id, {int? start}) async =>
      _map(await _c.post('/cinema/share-post', body: {'type': type, 'id': id, if (start != null) 'start': start}, longJob: start != null))['created'] == true;

  /// Avant de publier : déjà fait ? de quel épisode vient l'extrait et jusqu'où il peut commencer.
  static Future<Map<String, dynamic>> shareOptions(String type, String id) async => _map(await _c.get('/cinema/share-options', query: {'type': type, 'id': id}));

  /// Fiche d'un créateur pour l'équipe : profil, gains, mouvements, signalements.
  static Future<Map<String, dynamic>> adminCreator(String userId) async => _map(await _c.get('/admin/cinema/creators/$userId'));

  /// Tous les encaissements des créateurs et les totaux.
  static Future<Map<String, dynamic>> adminCashouts() async => _map(await _c.get('/admin/cinema/cashouts'));

  static Future<void> adminCertify(String userId, bool certified) => _c.post('/admin/cinema/creators/$userId/certify', body: {'certified': certified});

  // ── Gestion (équipe) ──

  /// Droits de gestion du cinéma de la personne connectée (le serveur reste seul juge).
  static Future<CinemaRights> rights() async {
    try {
      final c = await UsersApi.capabilities();
      if (c['is_staff'] != true) return const CinemaRights();
      final perms = ((c['permissions'] as List?) ?? const []).map((e) => '$e').toSet();
      final all = c['type'] == 'super_admin' || perms.contains('cinema.manage') || perms.contains('content.moderate');
      bool has(String p) => all || perms.contains(p);
      return CinemaRights(create: has('cinema.create'), edit: has('cinema.edit'), delete: has('cinema.delete'), stats: has('cinema.stats'),
          manage: c['type'] == 'super_admin' || perms.contains('cinema.manage'));
    } catch (_) {
      return const CinemaRights();
    }
  }

  static Future<List<Map<String, dynamic>>> adminTitles() async => _list(await _c.get('/admin/cinema/titles'));

  static Future<Map<String, dynamic>> createTitle(Map<String, dynamic> body) async => _map(await _c.post('/admin/cinema/titles', body: body));

  static Future<Map<String, dynamic>> updateTitle(String id, Map<String, dynamic> body) async => _map(await _c.patch('/admin/cinema/titles/$id', body: body));

  static Future<void> deleteTitle(String id) => _c.delete('/admin/cinema/titles/$id');

  static Future<Map<String, dynamic>> createEpisode(String titleId, Map<String, dynamic> body) async => _map(await _c.post('/admin/cinema/titles/$titleId/episodes', body: body));

  static Future<Map<String, dynamic>> updateEpisode(String id, Map<String, dynamic> body) async => _map(await _c.patch('/admin/cinema/episodes/$id', body: body));

  static Future<void> deleteEpisode(String id) => _c.delete('/admin/cinema/episodes/$id');

  static Future<void> deleteTrack(String episodeId, String kind, String lang) => _c.delete('/admin/cinema/episodes/$episodeId/$kind/$lang');

  /// [period] : today, yesterday, 3, 7, 30 ou 90 (derniers jours, aujourd'hui compris).
  static Future<Map<String, dynamic>> stats({String period = '30'}) async => _map(await _c.get('/admin/cinema/stats', query: {'period': period}));

  /// Promo de fin d'épisode : `{video_url, link_url, label}`.
  static Future<Map<String, dynamic>> promo() async => _map(await _c.get('/admin/cinema/promo'));

  /// Envoie la vidéo de la promo (lue par morceaux sur téléphone) puis l'annonce au serveur.
  static Future<Map<String, dynamic>> uploadPromo({Uint8List? bytes, String? path, required int size, required String contentType, void Function(double)? onProgress}) async {
    final u = _map(await _c.post('/admin/cinema/promo/upload-url', body: {'content_type': contentType, 'size': size}));
    await _put('${u['upload_url']}', contentType: contentType, bytes: bytes, path: path, size: size, onProgress: onProgress);
    return _map(await _c.post('/admin/cinema/promo/uploaded', body: {'key': u['key']}));
  }

  /// Lien ouvert par le bouton (https) et texte du bouton.
  static Future<Map<String, dynamic>> updatePromo({String? linkUrl, String? label}) async =>
      _map(await _c.put('/admin/cinema/promo', body: {'link_url': linkUrl, 'label': label}));

  static Future<Map<String, dynamic>> deletePromo() async => _map(await _c.delete('/admin/cinema/promo'));

  /// Pubs du cinéma : `{unlock_ads, mid_ads, unlock_hours, preview_seconds}` (lecture par l'équipe du cinéma).
  static Future<Map<String, dynamic>> adSettings() async => _map(await _c.get('/admin/cinema/ads'));

  /// Modifie les nombres de pubs (droit « tout gérer »).
  static Future<Map<String, dynamic>> updateAdSettings({required int unlockAds, required int midAds}) async =>
      _map(await _c.put('/admin/cinema/ads', body: {'unlock_ads': unlockAds, 'mid_ads': midAds}));

  /// Envoi direct vers le stockage, par morceaux de 1 Mo (sur téléphone : lus depuis le fichier, jamais tout en mémoire).
  static Future<void> _put(String url, {required String contentType, Uint8List? bytes, String? path, required int size, void Function(double)? onProgress}) async {
    final req = http.StreamedRequest('PUT', Uri.parse(url))
      ..headers['Content-Type'] = contentType
      ..contentLength = size;
    final Stream<List<int>> source = path != null ? File(path).openRead() : Stream<List<int>>.fromIterable([for (var i = 0; i < bytes!.length; i += 1 << 20) bytes.sublist(i, (i + (1 << 20)).clamp(0, bytes.length))]);
    var sent = 0;
    final pump = source.listen((chunk) {
      req.sink.add(chunk);
      sent += chunk.length;
      onProgress?.call(size > 0 ? (sent / size * 0.95).clamp(0.0, 0.95) : 0);
    }, onDone: () => req.sink.close(), onError: (Object e) {
      req.sink.addError(e);
      req.sink.close();
    }, cancelOnError: true);
    final res = await http.Client().send(req);
    await pump.asFuture<void>().catchError((_) {});
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception('Envoi interrompu (${res.statusCode}). Réessaie.');
    }
    onProgress?.call(1);
  }

  /// Envoi d'un fichier (vidéo sans voix, voix off ou sous-titres d'une langue) directement vers le stockage, puis annonce au serveur.
  /// Sur téléphone, [path] : le fichier est lu par morceaux (jamais 300 Mo en mémoire) ; sur le web, [bytes]. [onProgress] reçoit 0 à 1.
  static Future<Map<String, dynamic>> uploadFile(String episodeId, {required String kind, String? lang, String? label, Uint8List? bytes, String? path, required int size, required String contentType, bool createPost = false, void Function(double)? onProgress}) async {
    final u = _map(await _c.post('/admin/cinema/episodes/$episodeId/upload-url', body: {'kind': kind, if (lang != null) 'lang': lang, 'content_type': contentType, 'size': size}));
    await _put('${u['upload_url']}', contentType: contentType, bytes: bytes, path: path, size: size, onProgress: onProgress);
    final done = _map(await _c.post('/admin/cinema/episodes/$episodeId/uploaded', body: {'kind': kind, 'key': u['key'], if (lang != null) 'lang': lang, if (label != null) 'label': label, if (kind == 'video') 'create_post': createPost}));
    onProgress?.call(1);
    return done;
  }
}

/// Annulation d'un envoi en cours.
class UploadCancel {
  bool cancelled = false;

  void cancel() => cancelled = true;
}

class UploadCancelled implements Exception {
  @override
  String toString() => 'Envoi annulé.';
}

/// Avancement réel d'un envoi : [fraction] de 0 à 1, vitesse moyenne des dernières secondes, temps restant estimé ([secondsLeft] null tant qu'on ne peut pas l'estimer).
class UploadProgress {
  const UploadProgress({required this.fraction, required this.sentBytes, required this.totalBytes, required this.bytesPerSecond, required this.secondsLeft});

  final double fraction;
  final int sentBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final int? secondsLeft;
}

/// Compte les octets réellement partis et calcule la vitesse sur les 15 dernières secondes ; émet chaque seconde, même à l'arrêt.
class _UploadMeter {
  _UploadMeter(this.total, this.onProgress) {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _emit());
    _emit();
  }

  final int total;
  final void Function(UploadProgress)? onProgress;
  int _sent = 0;
  bool _done = false;
  late final Timer _timer;
  final List<(int, int)> _samples = [];

  int _lastEmit = 0;

  void add(int n) {
    _sent = (_sent + n).clamp(0, total);
    if (DateTime.now().millisecondsSinceEpoch - _lastEmit >= 300) _emit();   // le pourcentage suit sans attendre la seconde suivante
  }

  /// Émet l'état courant tout de suite (fin d'un morceau).
  void flush() => _emit();

  void finish() {
    _sent = total;
    _done = true;
    _emit();
  }

  void dispose() => _timer.cancel();

  void _emit() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastEmit = now;
    _samples.add((now, _sent));
    while (_samples.length > 1 && now - _samples.first.$1 > 15000) {
      _samples.removeAt(0);
    }
    final span = (now - _samples.first.$1) / 1000;
    final speed = span >= 2 ? math.max(0, _sent - _samples.first.$2) / span : 0.0;
    final left = total - _sent;
    onProgress?.call(UploadProgress(
      fraction: _done ? 1 : (_sent / total).clamp(0.0, 0.99),
      sentBytes: _sent,
      totalBytes: total,
      bytesPerSecond: speed,
      secondsLeft: speed > 1024 && left > 0 ? (left / speed).ceil() : null,
    ));
  }
}

/// Ce que la personne peut faire dans la gestion du cinéma.
class CinemaRights {
  const CinemaRights({this.create = false, this.edit = false, this.delete = false, this.stats = false, this.manage = false});

  final bool create;
  /// « Tout gérer » : seul ce droit modifie les nombres de pubs.
  final bool manage;
  final bool edit;
  final bool delete;
  final bool stats;

  bool get any => create || edit || delete || stats;
}
