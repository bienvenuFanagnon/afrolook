import '../media_fingerprint.dart';
import '../post_source_link.dart';
import 'post_diffusion.dart';
import '../../models/post_widget.dart';
import 'dart:io';

import 'package:afrolook_api_client/afrolook_api_client.dart';
import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/services/api/api_gateway.dart';
import 'package:afrotok/services/api/post_mapper.dart';
import 'package:afrotok/services/api/posts_mapper.dart';
import 'package:afrotok/services/post_source_link.dart';
import 'package:afrotok/services/stall_guard.dart';
import 'package:afrotok/services/template_link.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:video_compress/video_compress.dart';

/// Accès à l'API pour les publications (création, lecture, réactions, favoris, signalement) : aucun retour à Firebase en cas d'erreur.
/// Les erreurs sont des [ApiException] (code stable + message en français) : l'écran les affiche et propose « Réessayer ».
class PostsApi {
  PostsApi._();

  static ApiClient get _c => ApiGateway.instance.client;

  /// Clés des contrôles IA montrés avant de publier (GET /posts/rules : off_topic, nudity…) ; la liste par défaut si l'API ne répond pas.
  static Future<List<String>> aiRules() async {
    try {
      final d = ApiClient.data(await _c.get('/posts/rules'));
      final items = d is Map ? (d['items'] as List? ?? const []).map((e) => '$e').where((e) => e.isNotEmpty).toList() : <String>[];
      return items.isEmpty ? kAiRuleKeys : items;
    } catch (_) {
      return kAiRuleKeys;
    }
  }

  static Map<String, dynamic> _asMap(dynamic r) {
    final d = ApiClient.data(r);
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  // ── Lecture ──
  /// Une publication (null si introuvable ou supprimée).
  static Future<Post?> get(String id) async {
    try {
      return postFromApi(_asMap(await _c.get('/posts/$id')));
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// Réponses en vidéo faites à un post (les plus récentes d'abord, première page).
  static Future<List<Post>> replies(String postId) async {
    final d = ApiClient.data(await _c.get('/posts/$postId/replies'));
    return d is List ? [for (final m in d.whereType<Map>()) postFromApi(Map<String, dynamic>.from(m))] : <Post>[];
  }

  /// Plusieurs publications (les introuvables sont ignorées), en parallèle.
  static Future<List<Post>> getMany(Iterable<String> ids) async {
    final out = await Future.wait(ids.map((id) async {
      try {
        return await get(id);
      } catch (e) {
        if (kDebugMode) debugPrint('❌ API PUBLICATION $id : $e');
        return null;
      }
    }));
    return out.whereType<Post>().toList();
  }

  // ── Écriture ──
  /// Crée une publication. [uploadIds] : fichiers déjà téléversés et confirmés ([UploadsApi.upload]).
  static Future<Post> create({
    String? description,
    String? linkUrl,
    String? category,
    bool? isMonetized,
    List<String> uploadIds = const [],
    List<String> countries = const [],
    List<String> interests = const [],
    String? channelId,
    bool? freePreview,
    DateTime? eventDate,
    String? thumbnailUploadId,
    String? studioTemplate,
    int? videoWidth,
    int? videoHeight,
    String? captureSource,
  }) async {
    // Modèle payant d'une personne : l'utilisation est payée AVANT la publication (la clé d'achat dépend du montage : un nouvel essai ne repaie pas)
    await PostTemplateLink.payIfNeeded();
    final templateJob = PostTemplateLink.jobIdFor(studioTemplate ?? PostTemplateLink.fields()['studioTemplate'] as String?);
    // Origine du média (filmé ou enregistré dans l'application / choisi dans la galerie) : posée par le parcours « Créer un post », consommée ici une seule fois
    final source = captureSource ?? PostSourceLink.take();
    // Effet de voix (audio) et publication à laquelle on répond en vidéo : posés par le parcours, consommés ici une seule fois
    final voiceEffect = PostVoiceLink.take();
    final replyToId = PostReplyLink.take();
    final studioPins = PostPinLink.take();
    final widgets = PostWidgetsLink.take();   // sondage, question, lien… posés dans l'éditeur : envoyés une seule fois avec la publication
    final external = PostExternalLink.take();   // vidéo portant la marque d'un autre réseau : « C'est ma vidéo », vérifiée par la modération avant publication
    final fingerprint = PostFingerprintLink.take();
    final ai = PostAiLink.take();   // contrôle IA (04/12/2026) : « Généré par IA » et confirmation lue (preuve seulement, jamais exigée par l'API)   // empreinte visuelle : le serveur refuse un contenu déjà publié par un autre compte
    final body = <String, dynamic>{
      if (external != null && uploadIds.isNotEmpty) ...{'external_mark': external.$1, 'own_claim': external.$2},
      if (fingerprint != null && uploadIds.isNotEmpty) 'media_fingerprint': fingerprint,
      if (source != null && uploadIds.isNotEmpty) 'capture_source': source,
      if (voiceEffect != null && uploadIds.isNotEmpty) 'voice_effect': voiceEffect,
      if (replyToId != null) 'reply_to_id': replyToId,
      if (ai != null) ...{'ai_generated': ai.$1, 'rules_ack': ai.$2},
      if (studioPins != null && uploadIds.isNotEmpty) 'studio_pins': studioPins,
      if (widgets != null) 'widgets': widgets,
      if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
      if (linkUrl != null && linkUrl.trim().isNotEmpty) 'link_url': linkUrl.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
      if (isMonetized != null) 'is_monetized': isMonetized,
      if (uploadIds.isNotEmpty) 'upload_ids': uploadIds,
      if (countries.isNotEmpty) 'countries': countries,
      if (interests.isNotEmpty) 'interests': interests,
      if (channelId != null && channelId.isNotEmpty) 'channel_id': channelId,
      if (freePreview != null) 'free_preview': freePreview,
      if (eventDate != null) 'event_date': eventDate.toUtc().toIso8601String(),
      if (thumbnailUploadId != null && thumbnailUploadId.isNotEmpty) 'thumbnail_upload_id': thumbnailUploadId,
      if (templateJob != null) 'template_job_id': templateJob,
      if (studioTemplate != null && studioTemplate.isNotEmpty) 'studio_template': studioTemplate.length > 120 ? studioTemplate.substring(0, 120) : studioTemplate,
      if (videoWidth != null && videoHeight != null && videoWidth > 0 && videoHeight > 0) ...{'video_width': videoWidth, 'video_height': videoHeight},
    };
    // Clé d'idempotence : un nouvel essai réseau ne crée pas deux publications.
    final r = await _c.post('/posts', body: body, idempotencyKey: ApiClient.newIdempotencyKey());
    if (_asMap(r)['pending_review'] == true) PostExternalLink.markPending();   // en vérification par la modération
    return postFromApi(_asMap(r));
  }

  /// Contrôle avant publication : ce contenu (empreinte calculée sur le téléphone) existe-t-il déjà chez un AUTRE compte ? Rend le pseudo de l'auteur d'origine, « » si inconnu, null si aucun doublon
  /// (ou si le contrôle n'a pas pu se faire : on ne bloque jamais sur un échec technique).
  static Future<String?> duplicateOf(String kind, List<String> hashes) async {
    if (hashes.isEmpty) return null;
    try {
      final r = await _c.post('/posts/fingerprint-check', body: {'kind': kind, 'media_fingerprint': hashes});
      final d = ApiClient.data(r);
      if (d is Map && d['duplicate'] == true) return (d['author'] as String?) ?? '';
    } catch (_) {}
    return null;
  }

  /// Résultat d'un contrôle d'authenticité fait sur ce téléphone pendant une lecture : « clean » ou « mark » (+ marque). Rend l'état public de la vidéo (validated, flagged, null).
  static Future<String?> reportAuthenticity(String postId, {required bool clean, String? mark}) async {
    try {
      final r = await _c.post('/posts/$postId/authenticity', body: {'result': clean ? 'clean' : 'mark', if (!clean && mark != null) 'mark': mark});
      final d = ApiClient.data(r);
      return d is Map ? d['authenticity'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  /// Onglet « Suivis » de la page des vidéos verticales : vidéos des comptes et canaux suivis, du plus récent au plus ancien.
  static Future<({List<Map<String, dynamic>> items, String? next})> followingVideos({String? cursor, int limit = 10}) async {
    final r = await _c.get('/feed/videos/following', query: {'limit': limit, if (cursor != null) 'cursor': cursor});
    final m = Map<String, dynamic>.from(r as Map);
    final items = ((m['data'] as List?) ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    return (items: items, next: m['next_cursor'] as String?);
  }

  static Future<Post> update(String id, {String? description, String? linkUrl, String? category}) async {
    final r = await _c.patch('/posts/$id', body: {
      if (description != null) 'description': description,
      if (linkUrl != null) 'link_url': linkUrl,
      if (category != null) 'category': category,
    });
    return postFromApi(_asMap(r));
  }

  /// L'auteur supprime sa publication ; un membre de l'équipe avec le droit de modération peut supprimer celle d'un autre (motif facultatif, gardé au journal de modération).
  static Future<void> delete(String id, {String? reason}) async {
    final r = reason?.trim() ?? '';
    await _c.delete('/posts/$id', body: r.isEmpty ? null : {'reason': r});
  }

  // ── Réactions ──
  /// J'aime. Erreur 402 `insufficient_coins` possible (pièces insuffisantes) : [ApiException.isInsufficientCoins].
  /// Renvoie false si la personne avait déjà aimé.
  static Future<bool> like(String id) async => _asMap(await _c.put('/posts/$id/reaction'))['already'] != true;

  static Future<void> unlike(String id) async {
    await _c.delete('/posts/$id/reaction');
  }

  static Future<void> favorite(String id) async {
    await _c.put('/posts/$id/favorite');
  }

  static Future<void> unfavorite(String id) async {
    await _c.delete('/posts/$id/favorite');
  }

  /// [type] : `standard` ou `wrong_category`.
  static Future<void> report(String id, {String type = 'standard'}) async {
    await _c.post('/posts/$id/report', body: {'type': type});
  }

  /// Compte un partage (`POST /posts/{id}/share`) : une seule fois par personne et par publication.
  /// Renvoie le nombre de partages tenu par le serveur et si ce partage vient d'être compté.
  static Future<({int count, bool counted})> share(String id) async {
    final d = _asMap(await _c.post('/posts/$id/share'));
    return (count: (d['count'] as num?)?.toInt() ?? 0, counted: d['already'] != true);
  }

  /// Signal de goût pour le fil : share, click, watch, skip, hide. Jamais bloquant (erreur ignorée).
  static Future<void> signal(String id, String type) async {
    try {
      await _c.post('/posts/$id/signal', body: {'type': type});
    } catch (e) {
      if (kDebugMode) debugPrint('API signal $type $id : $e');
    }
  }

  /// Visionnage ANONYME d'une vidéo (08/11/2026), envoyé UNE fois quand elle quitte l'écran : [bucket] = q (moins de la moitié), h (au moins la moitié),
  /// f (presque la fin), l (revue en boucle). Le serveur ajoute 1 à un compteur de la publication, sans garder qui a regardé. Jamais bloquant (erreur ignorée).
  static Future<void> watch(String id, String bucket, {int? durationSec}) async {
    try {
      await _c.post('/posts/$id/watch', body: {'b': bucket, if (durationSec != null) 'd': durationSec});
    } catch (e) {
      if (kDebugMode) debugPrint('API watch $bucket $id : $e');
    }
  }

  /// Carte « Diffusion » (vagues) : visible par tous. `null` si la publication n'est pas (encore) dans les vagues.
  static Future<PostDiffusion?> diffusion(String id) async {
    final m = _asMap(await _c.get('/posts/$id/diffusion'));
    return m.isEmpty ? null : PostDiffusion.fromJson(m);
  }

  /// Cadeau à une publication. [body] : voir `GiftController@toPost` (clé d'idempotence conservée par l'écran).
  static Future<Map<String, dynamic>> gift(String id, Map<String, dynamic> body, {String? idempotencyKey}) async =>
      _asMap(await _c.pay('/posts/$id/gifts', body: body, idempotencyKey: idempotencyKey));
}

/// Commentaires : 10 gratuits par publication, puis 1 pièce (erreur 402 `insufficient_coins` → proposer de recharger).
class CommentsApi {
  CommentsApi._();

  static ApiClient get _c => ApiGateway.instance.client;

  /// Une page de commentaires racine (du plus récent au plus ancien) ; les premières réponses de chacun sont chargées avec.
  static Future<ApiCommentPage> list(String postId, {String? cursor, int limit = 10, bool withReplies = true}) async {
    final r = await _c.get('/posts/$postId/comments', query: {'limit': limit, if (cursor != null) 'cursor': cursor});
    final rows = ((r as Map)['data'] as List? ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final comments = rows.map(commentFromApi).toList();
    if (withReplies) {
      await Future.wait(comments.where((c) => (c.comments ?? 0) > 0).map((c) async {
        try {
          c.responseComments = await replies(c.id!);
        } catch (e) {
          if (kDebugMode) debugPrint('❌ API RÉPONSES ${c.id} : $e');
        }
      }));
    }
    return ApiCommentPage(comments, r['next_cursor'] as String?);
  }

  /// Commentaire ouvert depuis une notification : le commentaire principal (avec ses réponses) et l'identifiant à mettre en évidence
  /// (la réponse elle-même quand la notification porte sur une réponse).
  static Future<({PostComment comment, String target})> thread(String commentId) async {
    final r = Map<String, dynamic>.from(await _c.get('/comments/$commentId') as Map);
    final c = commentFromApi(Map<String, dynamic>.from(r['data'] as Map));
    if ((c.comments ?? 0) > 0) c.responseComments = await replies(c.id!);
    return (comment: c, target: '${r['target_id'] ?? c.id}');
  }

  static Future<List<ResponsePostComment>> replies(String commentId, {int limit = 50}) async {
    final r = await _c.get('/comments/$commentId/replies', query: {'limit': limit});
    final rows = ((r as Map)['data'] as List? ?? const []).whereType<Map>();
    return rows.map((m) => replyFromApi(Map<String, dynamic>.from(m))).toList();
  }

  /// Envoie un commentaire (ou une réponse si [parentId]). [CommentSent.paidCoins] = pièces débitées (0 ou 1).
  static Future<CommentSent> send(String postId, {String? body, String? parentId, Map<String, dynamic>? sticker}) async {
    final r = await _c.post('/posts/$postId/comments', body: {
      if (body != null) 'body': body,
      if (parentId != null) 'parent_id': parentId,
      if (sticker != null) 'sticker': sticker,
    }, idempotencyKey: ApiClient.newIdempotencyKey());
    final m = Map<String, dynamic>.from(r as Map);
    final quota = m['quota'] is Map ? Map<String, dynamic>.from(m['quota'] as Map) : <String, dynamic>{};
    return CommentSent(Map<String, dynamic>.from(m['data'] as Map), quota);
  }

  static Future<CommentQuota> quota(String postId) async {
    final d = ApiClient.data(await _c.get('/posts/$postId/comment-quota'));
    return CommentQuota.fromJson(d is Map ? Map<String, dynamic>.from(d) : const {});
  }

  static Future<void> delete(String commentId) async {
    await _c.delete('/comments/$commentId');
  }

  /// J'aime un commentaire ou une réponse. Réponse : {ok, already, paid, reason} (reason = insufficient ou own : le j'aime reste compté).
  static Future<Map<String, dynamic>> like(String commentId) async {
    final d = ApiClient.data(await _c.put('/comments/$commentId/like'));
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  static Future<void> unlike(String commentId) async {
    await _c.delete('/comments/$commentId/like');
  }

  /// Cadeau (sticker ou pièces) sur un commentaire : voir `GiftController@toComment`.
  static Future<Map<String, dynamic>> gift(String commentId, Map<String, dynamic> body, {String? idempotencyKey}) async {
    final d = ApiClient.data(await _c.pay('/comments/$commentId/gifts', body: body, idempotencyKey: idempotencyKey));
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }
}

class ApiCommentPage {
  ApiCommentPage(this.comments, this.nextCursor);
  final List<PostComment> comments;
  final String? nextCursor;
}

class CommentSent {
  CommentSent(this.json, this.quota);
  final Map<String, dynamic> json;
  final Map<String, dynamic> quota;
  PostComment get comment => commentFromApi(json);
  ResponsePostComment get reply => replyFromApi(json);
  int get paidCoins => (quota['paid_coins'] as num?)?.toInt() ?? 0;
}

/// Quota de commentaires d'une publication.
class CommentQuota {
  CommentQuota({required this.freeLeft, required this.price, required this.raw});
  final int freeLeft;
  final int price;
  final Map<String, dynamic> raw;
  factory CommentQuota.fromJson(Map<String, dynamic> j) => CommentQuota(
        freeLeft: (j['free_left'] as num?)?.toInt() ?? 0,
        price: (j['price'] as num?)?.toInt() ?? (j['price_coins'] as num?)?.toInt() ?? 1,
        raw: j,
      );
}

/// Téléversements : URL signée, dépôt direct sur R2, confirmation. Renvoie l'identifiant à passer à [PostsApi.create].
class UploadsApi {
  UploadsApi._();

  static ApiClient get _c => ApiGateway.instance.client;

  static const _mime = {
    'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp', 'gif': 'image/gif',
    'mp4': 'video/mp4', 'mov': 'video/quicktime', 'webm': 'video/webm',
    'mp3': 'audio/mpeg', 'm4a': 'audio/mp4', 'aac': 'audio/aac', 'wav': 'audio/wav', 'ogg': 'audio/ogg',
  };

  static String contentTypeFor(String path) {
    final i = path.lastIndexOf('.');
    final ext = i < 0 ? '' : path.substring(i + 1).toLowerCase();
    return _mime[ext] ?? 'application/octet-stream';
  }

  /// Vidéos que l'API n'accepte pas telles quelles pour une publication (iPhone : .mov HEVC…) : converties en MP4 avant l'envoi.
  static const _videoToConvert = {'mov', 'm4v', '3gp', 'avi', 'mkv', 'wmv', 'mpg', 'mpeg'};

  /// Photos que l'API n'accepte pas telles quelles (iPhone : HEIC…) : converties en JPEG avant l'envoi.
  static const _imageToConvert = {'heic', 'heif', 'tif', 'tiff', 'bmp', 'avif', 'jfif'};

  static String _ext(String path) {
    final i = path.lastIndexOf('.');
    return i < 0 ? '' : path.substring(i + 1).toLowerCase();
  }

  /// Rend le fichier acceptable par l'API (publications publiques) : .mov et autres vidéos -> MP4, HEIC et autres images -> JPEG.
  /// Un fichier déjà accepté est renvoyé tel quel ; si la conversion échoue, on garde l'original (l'API dira alors le format refusé).
  @visibleForTesting
  static Future<File> normalizeForPost(File file) async {
    final ext = _ext(file.path);
    try {
      if (_videoToConvert.contains(ext)) {
        final info = await VideoCompress.compressVideo(file.path, quality: VideoQuality.Res1920x1080Quality, deleteOrigin: false, includeAudio: true);
        final out = info?.file;
        if (out != null && await out.exists() && await out.length() > 0) return out;
      } else if (_imageToConvert.contains(ext)) {
        final target = '${file.path}.jpg';
        final out = await FlutterImageCompress.compressAndGetFile(file.path, target, format: CompressFormat.jpeg, quality: 92, keepExif: false);
        if (out != null) return File(out.path);
      }
    } catch (e) {
      debugPrint('Conversion du fichier ($ext) impossible : $e');
    }
    return file;
  }

  /// Téléverse un fichier local. [onProgress] : 0.0 à 1.0.
  static Future<String> upload(File file, {String? contentType, bool private = false, void Function(double)? onProgress}) async {
    // fichiers payants : l'API accepte .mov et autres tels quels ; publications : conversion des formats d'iPhone
    final f = (private || contentType != null) ? file : await normalizeForPost(file);
    final bytes = await f.readAsBytes();
    return uploadBytes(bytes, contentType: contentType ?? contentTypeFor(f.path), private: private, onProgress: onProgress);
  }

  static Future<String> uploadBytes(Uint8List bytes, {required String contentType, bool private = false, void Function(double)? onProgress}) async {
    final r = await _c.post('/uploads', body: {'content_type': contentType, 'size': bytes.length, if (private) 'private': true});
    final d = Map<String, dynamic>.from(ApiClient.data(r) as Map);
    final id = d['upload_id'] as String;
    final headers = Map<String, dynamic>.from(d['headers'] as Map? ?? {'Content-Type': contentType});
    final code = await putSigned(Dio(), d['url'] as String, headers, bytes, onProgress: onProgress);
    if (code < 200 || code >= 300) {
      throw ApiException(status: code, code: 'upload_failed', message: "L'envoi du fichier a échoué. Réessayez.");
    }
    await _c.post('/uploads/$id/complete');
    return id;
  }

  /// Envoi arrêté si plus rien ne part pendant ce délai (la connexion comprise).
  static const stallTimeout = Duration(seconds: 60);

  /// Taille d'un bloc envoyé : le pourcentage avance bloc par bloc.
  static const chunkSize = 64 * 1024;

  /// Le fichier part par petits blocs : donné en un seul, le pourcentage affichait 100 % dès le début.
  @visibleForTesting
  static Stream<List<int>> chunks(Uint8List bytes, {int size = chunkSize}) async* {
    for (var i = 0; i < bytes.length; i += size) {
      yield Uint8List.sublistView(bytes, i, i + size < bytes.length ? i + size : bytes.length);
    }
  }

  /// Dépose [bytes] sur l'adresse signée et renvoie le code de réponse. Envoi figé : [ApiException] `upload_stalled`.
  @visibleForTesting
  static Future<int> putSigned(Dio dio, String url, Map<String, dynamic> headers, Uint8List bytes, {void Function(double)? onProgress, Duration stall = stallTimeout}) async {
    final stalledError = ApiException(status: 0, code: 'upload_stalled', message: "L'envoi n'avance plus. Vérifie ta connexion puis réessaie.");
    final cancel = CancelToken();
    var stalled = false;
    final guard = StallGuard(
      stall: stall,
      onStall: () {
        stalled = true;
        cancel.cancel();
      },
    );
    try {
      final res = await dio.put<dynamic>(
        url,
        data: chunks(bytes),
        cancelToken: cancel,
        options: Options(
          headers: {...headers, Headers.contentLengthHeader: bytes.length},
          validateStatus: (_) => true,
          sendTimeout: const Duration(minutes: 30), // une connexion lente mais qui avance doit pouvoir finir
          receiveTimeout: const Duration(minutes: 2),
        ),
        onSendProgress: (sent, total) {
          if (total <= 0) return;
          // tout est parti : on attend la réponse (receiveTimeout), plus aucun avancement à surveiller
          sent >= total ? guard.stop() : guard.progress(sent / total);
          onProgress?.call(sent / total);
        },
      );
      return res.statusCode ?? 0;
    } on DioException catch (e) {
      if (stalled || e.type == DioExceptionType.sendTimeout) throw stalledError;
      rethrow;
    } finally {
      guard.stop();
    }
  }
}

/// Contrôles IA des publications (04/12/2026), dans l'ordre de l'API.
const List<String> kAiRuleKeys = ['off_topic', 'nudity', 'violence', 'hate', 'scam', 'minors', 'other_networks', 'duplicate'];

/// Texte français de chaque contrôle (traduit à l'affichage par context.tr).
const Map<String, String> kAiRuleLabels = {
  'off_topic': 'Contenu hors-sujet par rapport au type choisi',
  'nudity': 'Nudité ou contenu sexuel',
  'violence': 'Violence, armes, drogue',
  'hate': 'Haine, harcèlement, menaces',
  'scam': 'Arnaques et spam',
  'minors': 'Contenu impliquant des mineurs',
  'other_networks': "Logos et filigranes d'autres réseaux (TikTok, Instagram, Snapchat, X)",
  'duplicate': 'Contenu déjà publié sur Afrolook',
};

