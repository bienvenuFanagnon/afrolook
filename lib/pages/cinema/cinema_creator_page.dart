import '../../widgets/busy_dialog.dart';
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../l10n/tr.dart';
import '../../services/api/cinema_api.dart';
import '../../services/api/posts_api.dart';
import '../../theme/app_colors.dart';
import '../contact.dart';
import '../user/monetisation.dart';
import 'cinema_channel_page.dart';

/// Espace créateur de Cartoon Cinéma (19/12/2026) : profil à créer (conditions à accepter), validation par l'équipe, puis séries,
/// épisodes et envoi des vidéos. La mise en ligne est automatique ; l'équipe peut retirer une vidéo.
class CinemaCreatorPage extends StatefulWidget {
  const CinemaCreatorPage({super.key});

  @override
  State<CinemaCreatorPage> createState() => _CinemaCreatorPageState();
}

class _CinemaCreatorPageState extends State<CinemaCreatorPage> {
  Map<String, dynamic>? _me;
  List<Map<String, dynamic>> _titles = const [];
  String? _error;
  String? _busy;
  double _progress = 0;
  bool _sending = false;
  Timer? _refresh;   // tant qu'une vidéo se prépare, la page se met à jour toute seule

  /// Vrai tant que la vidéo envoyée n'est ni en ligne ni en échec.
  bool _preparing(Map e) => e['has_source'] == true && e['blocked'] != true && e['status'] != 'ready' && e['status'] != 'failed';

  final _name = TextEditingController();
  final _about = TextEditingController();
  final _country = TextEditingController();
  final _whatsapp = TextEditingController();
  final _sample = TextEditingController();
  bool _okTerms = false, _okReview = false, _okPayment = false;

  Map<String, dynamic>? get _profile => _me?['profile'] is Map ? Map<String, dynamic>.from(_me!['profile'] as Map) : null;

  @override
  void dispose() {
    _refresh?.cancel();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_me == null && _error == null) _load();
  }

  Future<void> _load() async {
    try {
      final me = await CinemaApi.creator(Localizations.localeOf(context).languageCode);
      final approved = me['profile'] is Map && (me['profile'] as Map)['status'] == 'approved';
      final titles = approved ? await CinemaApi.creatorTitles() : const <Map<String, dynamic>>[];
      if (!mounted) return;
      _refresh?.cancel();
      if (titles.any((t) => ((t['episodes'] as List?) ?? const []).whereType<Map>().any(_preparing))) _refresh = Timer(const Duration(seconds: 15), _load);
      final p = me['profile'] is Map ? me['profile'] as Map : null;
      if (p != null && _name.text.isEmpty) {
        _name.text = '${p['display_name'] ?? ''}';
        _about.text = '${p['about'] ?? ''}';
        _country.text = '${p['country'] ?? ''}';
        _whatsapp.text = '${p['whatsapp'] ?? ''}';
        _sample.text = '${p['sample_url'] ?? ''}';
      }
      setState(() {
        _me = me;
        _titles = titles;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    }
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _apply() async {
    if (_name.text.trim().length < 2 || _about.text.trim().length < 20) {
      _toast(context.tr('Donnez votre nom de créateur et présentez-vous en 20 caractères au moins.'));
      return;
    }
    if (!_okTerms || !_okReview || !_okPayment) {
      _toast(context.tr('Cochez les trois engagements pour continuer.'));
      return;
    }
    setState(() => _sending = true);
    String? v(TextEditingController c) => c.text.trim().isEmpty ? null : c.text.trim();
    try {
      await CinemaApi.creatorApply({
        'display_name': _name.text.trim(), 'about': _about.text.trim(), 'country': v(_country)?.toUpperCase(), 'whatsapp': v(_whatsapp), 'sample_url': v(_sample),
        'accept_terms': true, 'accept_review': true, 'accept_payment': true, 'rules_version': '${_me?['rules_version'] ?? '1'}',
      });
      await _load();
      if (!mounted) return;
      final go = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.tr('Dernière étape : contactez-nous')),
          content: Text(ctx.tr('Pour faire valider votre profil, contactez-nous.')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Plus tard'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Nous contacter'))),
          ],
        ),
      );
      if (go == true && mounted) _openContact();
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final p = _profile;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, elevation: 0, title: Text(context.tr('Espace créateur'), style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)), iconTheme: IconThemeData(color: c.textPrimary)),
      body: _me == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!, style: TextStyle(color: c.danger)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.fromLTRB(14, 8, 14, 32), children: [
                if (p != null && p['status'] == 'approved') ..._space(c) else if (p != null && p['status'] == 'pending') ...[
                  _notice(c, Icons.lock_clock_rounded, context.tr('Demande en cours d\'étude'), context.tr('Notre équipe regarde votre profil. Vous recevrez une notification dès qu\'il est accepté.')),
                  ..._contact(c),
                  ..._terms(c),
                ] else if (p != null && p['status'] == 'suspended') ...[
                  _notice(c, Icons.block_rounded, context.tr('Compte créateur suspendu'), context.tr('Vos vidéos sont hors ligne et votre solde Cinéma est gelé. Motif : {r}', {'r': '${p['status_reason'] ?? ''}'})),
                ] else ...[
                  if (p != null) _notice(c, Icons.info_outline_rounded, context.tr('Demande refusée'), '${p['status_reason'] ?? ''}'),
                  ..._form(c),
                ],
              ]),
            ),
    );
  }

  Widget _box(AppColors c, {required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
        child: child,
      );

  Widget _notice(AppColors c, IconData icon, String title, String text) => _box(c,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: c.primary),
        const SizedBox(width: 10),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w900)),
          if (text.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(text, style: TextStyle(color: c.textSecondary, fontSize: 13))),
        ])),
      ]));

  List<Widget> _terms(AppColors c) => [
        Padding(padding: const EdgeInsets.fromLTRB(2, 6, 2, 8), child: Text(context.tr('Conditions et paiement'), style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900))),
        for (final t in ((_me?['terms'] as List?) ?? const []).whereType<Map>())
          _box(c, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${t['title']}', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 4),
            Text('${t['text']}', style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.35)),
          ])),
      ];

  void _openContact() => Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactPage()));

  /// Règle du 19/12/2026 : un profil n'est validé qu'après un échange avec l'équipe (hors de l'application) ; on conduit vers la page Contact.
  List<Widget> _contact(AppColors c) => [
        _notice(c, Icons.support_agent_rounded, context.tr('Contactez-nous pour la validation'), context.tr('Pour faire valider votre profil, contactez-nous.')),
        OutlinedButton.icon(onPressed: _openContact, icon: const Icon(Icons.support_agent_rounded), label: Text(context.tr('Nous contacter'))),
        const SizedBox(height: 12),
      ];

  List<Widget> _form(AppColors c) {
    Widget check(bool value, String label, ValueChanged<bool> onChanged) => CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: value,
          onChanged: (v) => setState(() => onChanged(v == true)),
          title: Text(label, style: TextStyle(color: c.textPrimary, fontSize: 13)),
        );
    return [
      _notice(c, Icons.video_camera_front_rounded, context.tr('Devenir créateur'), context.tr('Créez votre profil, lisez les conditions, puis attendez la validation de notre équipe.')),
      TextField(controller: _name, maxLength: 60, decoration: InputDecoration(labelText: context.tr('Nom de créateur ou de studio'))),
      TextField(controller: _about, maxLength: 1000, maxLines: 4, decoration: InputDecoration(labelText: context.tr('Présentez-vous et vos œuvres'))),
      TextField(controller: _country, maxLength: 2, textCapitalization: TextCapitalization.characters, decoration: InputDecoration(labelText: context.tr('Pays (2 lettres, par exemple TG)'))),
      TextField(controller: _whatsapp, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: context.tr('Numéro WhatsApp'))),
      TextField(controller: _sample, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: context.tr('Lien vers un extrait (https://…)'))),
      const SizedBox(height: 10),
      ..._contact(c),
      ..._terms(c),
      check(_okTerms, context.tr('J\'accepte les conditions et je m\'engage à les respecter.'), (v) => _okTerms = v),
      check(_okReview, context.tr('Je sais que mes contenus sont vérifiés par les équipes Afrolook, qui peuvent les retirer.'), (v) => _okReview = v),
      check(_okPayment, context.tr('J\'ai compris les modalités de paiement et je les accepte.'), (v) => _okPayment = v),
      const SizedBox(height: 8),
      FilledButton(onPressed: _sending ? null : _apply, child: Text(_sending ? context.tr('Envoi…') : context.tr('Envoyer ma demande'))),
    ];
  }

  // ── Espace validé ──

  List<Widget> _space(AppColors c) => [
        _box(c, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${_profile?['display_name'] ?? ''}', style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(context.tr('Vos vidéos sont mises en ligne automatiquement après leur préparation. Les équipes peuvent les retirer.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(context.tr('Épisode : {a} secondes au minimum. Film : {b} minutes au minimum. Fichier : {c} Mo au maximum.', {'a': _minEpisode, 'b': _minFilm ~/ 60, 'c': _me?['max_video_mb'] ?? 1024}), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CinemaChannelPage(userId: '${_profile?['user_id']}'))), icon: const Icon(Icons.person_rounded), label: Text(context.tr('Voir ma page publique'))),
          OutlinedButton.icon(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MonetisationPage())), icon: const Icon(Icons.account_balance_wallet_rounded), label: Text(context.tr('Mes gains Cinéma'))),
        ])),
        if (_busy != null)
          _box(c, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_busy!, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: _progress > 0 ? _progress : null),
            const SizedBox(height: 6),
            Text(context.tr('Gardez cette page ouverte pendant l\'envoi.'), style: TextStyle(color: c.textSecondary, fontSize: 12)),
          ])),
        FilledButton.icon(onPressed: _busy == null ? _newTitle : null, icon: const Icon(Icons.add_rounded), label: Text(context.tr('Nouvelle série ou nouveau film'))),
        const SizedBox(height: 12),
        for (final t in _titles) _titleCard(c, t),
      ];

  int get _minEpisode => ((_me?['min_episode_seconds'] as num?) ?? 60).toInt();

  int get _minFilm => ((_me?['min_film_seconds'] as num?) ?? 1500).toInt();

  Widget _titleCard(AppColors c, Map<String, dynamic> t) {
    final episodes = ((t['episodes'] as List?) ?? const []).whereType<Map>().toList();
    final film = t['kind'] == 'film';
    return _box(c, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${t['title']}', style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900)),
      for (final e in episodes) _episodeRow(c, Map<String, dynamic>.from(e), film),
      if (!film || episodes.isEmpty)
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: _busy == null ? () => _newEpisode(t) : null, icon: const Icon(Icons.add_rounded), label: Text(film ? context.tr('Ajouter la vidéo') : context.tr('Ajouter un épisode')))),
    ]));
  }

  String _state(Map<String, dynamic> e) {
    if (e['blocked'] == true) return context.tr('Retiré par l\'équipe : {r}', {'r': '${e['block_reason'] ?? ''}'});
    if (e['has_source'] != true) return context.tr('Vidéo à envoyer');
    return switch ('${e['status']}') {
      'ready' => context.tr('En ligne · {n} vues', {'n': '${e['views_count'] ?? 0}'}),
      'failed' => context.tr('Préparation échouée : renvoyez la vidéo'),
      'processing' => context.tr('Préparation… {p} %', {'p': '${e['progress'] ?? 0}'}),
      _ => context.tr('En attente de préparation'),
    };
  }

  Widget _episodeRow(AppColors c, Map<String, dynamic> e, bool film) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(context.tr('Saison {s} · Ép. {n} · {t}', {'s': '${e['season']}', 'n': '${e['number']}', 't': '${e['name']}'}), style: TextStyle(color: c.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            if (_preparing(e)) ...[SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: c.primary)), const SizedBox(width: 6)],
            Expanded(child: Text(_state(e), style: TextStyle(color: e['blocked'] == true ? c.danger : c.textSecondary, fontSize: 12))),
          ]),
          if (e['post'] == 'pending' && e['blocked'] != true)
            Text(context.tr('Publication sur votre profil en préparation : elle apparaîtra quelques heures après la mise en ligne.'), style: TextStyle(color: c.accentText, fontSize: 11.5)),
          if (e['post'] == 'done') Text(context.tr('Publication créée sur votre profil.'), style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
        ]),
        trailing: Wrap(children: [
          if (e['has_source'] != true || e['status'] == 'failed') TextButton(onPressed: _busy == null ? () => _upload('${e['id']}', film) : null, child: Text(context.tr('Envoyer'))),
          IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: _busy == null ? () => _delete('${e['id']}') : null),
        ]),
      );

  Future<void> _newTitle() async {
    final done = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, backgroundColor: AppColors.of(context).surface, builder: (_) => const _CreatorTitleForm());
    if (done == true) _load();
  }

  Future<void> _newEpisode(Map<String, dynamic> t) async {
    final name = TextEditingController(text: t['kind'] == 'film' ? '${t['title']}' : '');
    final season = TextEditingController(text: '1');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Nouvel épisode')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, maxLength: 120, decoration: InputDecoration(labelText: ctx.tr('Titre de l\'épisode'))),
          if (t['kind'] != 'film') TextField(controller: season, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ctx.tr('Saison'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Annuler'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Choisir la vidéo'))),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty || !mounted) return;
    try {
      final body = {'name': name.text.trim(), 'season': int.tryParse(season.text.trim()) ?? 1};
      final e = await withBusyDialog(context, context.tr('Création de l\'épisode…'), (_) => CinemaApi.creatorCreateEpisode('${t['id']}', body));
      if (!mounted) return;
      await _upload('${e['id']}', t['kind'] == 'film');
    } catch (err) {
      if (mounted) _toast(CinemaApi.message(err));
    }
    if (mounted) _load();
  }

  /// Durée de la vidéo choisie (null si elle ne peut pas être lue ici : le serveur la vérifie de toute façon).
  Future<int?> _duration(String path) async {
    final v = VideoPlayerController.file(File(path));
    try {
      await v.initialize();
      return v.value.duration.inSeconds;
    } catch (_) {
      return null;
    } finally {
      await v.dispose();
    }
  }

  Future<void> _upload(String episodeId, bool film) async {
    final pick = await FilePicker.platform.pickFiles(type: FileType.video, withData: kIsWeb);
    final f = pick?.files.firstOrNull;
    final path = kIsWeb ? null : f?.path;
    if (f == null || (f.bytes == null && path == null) || !mounted) return;
    final max = ((_me?['max_video_mb'] as num?) ?? 1024).toInt();
    if (f.size > max * 1024 * 1024) {
      _toast(context.tr('Vidéo trop lourde : {n} Mo au maximum.', {'n': '$max'}));
      return;
    }
    final seconds = path == null ? null : await withBusyDialog(context, context.tr('Lecture de la vidéo…'), (_) => _duration(path));
    if (!mounted) return;
    if (seconds != null && seconds < (film ? _minFilm : _minEpisode)) {
      _toast(film
          ? context.tr('Vidéo trop courte : un film dure {n} minutes au minimum.', {'n': _minFilm ~/ 60})
          : context.tr('Vidéo trop courte : un épisode dure {n} secondes au minimum.', {'n': _minEpisode}));
      return;
    }
    final createPost = await askCinemaPost(context);
    if (!mounted) return;
    final ext = (f.extension ?? '').toLowerCase();
    final type = ext == 'mov' ? 'video/quicktime' : (ext == 'webm' ? 'video/webm' : 'video/mp4');
    setState(() {
      _busy = context.tr('Envoi de la vidéo ({n} Mo)…', {'n': (f.size / 1048576).toStringAsFixed(0)});
      _progress = 0;
    });
    try {
      final sending = context.tr('Envoi de la vidéo…');
      final checking = context.tr('Vérification de la vidéo…');
      await withBusyDialog(context, sending, hideLabel: context.tr('Masquer'), (update) => CinemaApi.creatorUpload(episodeId, bytes: f.bytes, path: path, size: f.size, contentType: type, createPost: createPost, onProgress: (v) {
            if (v < 1) {
              update(sending, v);
            } else {
              update(checking);
            }
            if (mounted) setState(() => _progress = v);
          }));
      if (mounted) _toast(context.tr('Vidéo reçue : elle sera en ligne après sa préparation (plusieurs minutes).'));
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    } finally {
      if (mounted) {
        setState(() => _busy = null);
        _load();
      }
    }
  }

  Future<void> _delete(String episodeId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Supprimer cet épisode ?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Annuler'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Supprimer'))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      if (!mounted) return;
      await withBusyDialog(context, context.tr('Suppression…'), (_) => CinemaApi.creatorDeleteEpisode(episodeId));
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    }
    if (mounted) _load();
  }
}

class _CreatorTitleForm extends StatefulWidget {
  const _CreatorTitleForm();

  @override
  State<_CreatorTitleForm> createState() => _CreatorTitleFormState();
}

class _CreatorTitleFormState extends State<_CreatorTitleForm> {
  final _title = TextEditingController();
  final _synopsis = TextEditingController();
  final _genre = TextEditingController();
  String _kind = 'series';
  String? _poster;
  bool _busy = false;
  String? _error;

  /// Message dans la fenêtre même : une notification du bas de page resterait cachée derrière cette fenêtre et le bouton semblerait ne rien faire.
  void _toast(String m) => setState(() => _error = m);

  Future<void> _pickPoster() async {
    final pick = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    final f = pick?.files.firstOrNull;
    if (pick == null) return;
    if (f?.bytes == null) {
      _toast(context.tr('Cette image n\'a pas pu être lue. Choisissez-en une autre, plus légère.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ext = (f!.extension ?? '').toLowerCase();
      final url = await UploadsApi.uploadBytes(f.bytes!, contentType: ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg'));
      if (mounted) setState(() => _poster = url);
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty || _poster == null) {
      _toast(context.tr('Donnez un titre et choisissez l\'affiche.'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await CinemaApi.creatorCreateTitle({
        'kind': _kind, 'title': _title.text.trim(), 'poster_url': _poster,
        if (_synopsis.text.trim().isNotEmpty) 'synopsis': _synopsis.text.trim(), if (_genre.text.trim().isNotEmpty) 'genre': _genre.text.trim(),
      });
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _toast(CinemaApi.message(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(context.tr('Nouvelle série ou nouveau film'), style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        SegmentedButton<String>(
          segments: [ButtonSegment(value: 'series', label: Text(context.tr('Série'))), ButtonSegment(value: 'film', label: Text(context.tr('Film')))],
          selected: {_kind},
          onSelectionChanged: (s) => setState(() => _kind = s.first),
        ),
        TextField(controller: _title, maxLength: 120, decoration: InputDecoration(labelText: context.tr('Titre'))),
        TextField(controller: _synopsis, maxLines: 3, maxLength: 2000, decoration: InputDecoration(labelText: context.tr('Résumé'))),
        TextField(controller: _genre, maxLength: 60, decoration: InputDecoration(labelText: context.tr('Genre (comédie, aventure…)'))),
        const SizedBox(height: 6),
        OutlinedButton.icon(onPressed: _busy ? null : _pickPoster, icon: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(_poster == null ? Icons.image_outlined : Icons.check_circle_rounded), label: Text(_poster == null ? context.tr('Choisir l\'affiche (image verticale)') : context.tr('Affiche choisie'))),
        if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: TextStyle(color: c.danger, fontSize: 13, fontWeight: FontWeight.w700))),
        const SizedBox(height: 8),
        FilledButton(onPressed: _busy ? null : _save, child: _busy ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(context.tr('Créer'))),
      ])),
    );
  }
}
