import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../services/api/cinema_api.dart';
import '../../services/api/posts_api.dart';
import '../../theme/app_colors.dart';
import 'cinema_widgets.dart';

/// Genres proposés (liste déroulante) : une seule liste pour les créateurs et l'équipe, pour que les filtres du Cinéma s'appuient sur des valeurs identiques.
/// Le genre est enregistré en français (comme il s'affiche partout) ; la liste est traduite à l'écran.
const List<String> kCinemaGenres = [
  'Action', 'Aventure', 'Animation', 'Comédie', 'Drame', 'Romance', 'Thriller', 'Horreur', 'Fantastique', 'Science-fiction', 'Policier', 'Mystère',
  'Historique', 'Biographie', 'Guerre', 'Western', 'Musical', 'Famille', 'Enfants', 'Société', 'Éducation', 'Religion et foi', 'Sport', 'Documentaire',
];

/// Public visé (liste déroulante), enregistré en français.
const List<String> kCinemaAudiences = ['Tous publics', '7 ans et plus', '12 ans et plus', '16 ans et plus', '18 ans et plus'];

/// Page de création (ou de modification) d'une série ou d'un film, pour l'équipe et pour les créateurs : une vraie page (et non une fenêtre qui
/// glisse du bas, trop petite sur certains écrans). Titre, résumé, genre et public en listes, affiche verticale choisie dans la galerie.
/// Le bouton Enregistrer reste visible en bas ; les erreurs s'affichent dans la page.
class CinemaTitleFormPage extends StatefulWidget {
  const CinemaTitleFormPage({super.key, this.title, this.creator = false});

  /// Titre à modifier ; null = nouvelle série ou nouveau film.
  final Map<String, dynamic>? title;

  /// Espace créateur (profil validé) ou gestion par l'équipe : l'appel au serveur n'est pas le même.
  final bool creator;

  /// Ouvre la page et rend vrai si la série ou le film a été enregistré.
  static Future<bool> open(BuildContext context, {Map<String, dynamic>? title, bool creator = false}) async =>
      await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CinemaTitleFormPage(title: title, creator: creator))) == true;

  @override
  State<CinemaTitleFormPage> createState() => _CinemaTitleFormPageState();
}

class _CinemaTitleFormPageState extends State<CinemaTitleFormPage> {
  late final _title = TextEditingController(text: widget.title?['title'] as String? ?? '');
  late final _synopsis = TextEditingController(text: widget.title?['synopsis'] as String? ?? '');
  late String _kind = widget.title?['kind'] as String? ?? 'series';
  late String? _genre = _canonical(widget.title?['genre'] as String?, kCinemaGenres);
  late String? _audience = _canonical(widget.title?['age_rating'] as String?, kCinemaAudiences);
  String? _posterUpload; // identifiant de l'image qui vient d'être envoyée
  Uint8List? _posterBytes; // aperçu de cette image
  bool _uploading = false;
  bool _saving = false;
  String? _error;

  bool get _isNew => widget.title == null;
  String? get _existingPoster => widget.title?['poster_url'] as String?;

  /// Une valeur déjà enregistrée à la main (« aventure ») est retrouvée dans la liste ; une valeur inconnue est gardée telle quelle (non perdue).
  static String? _canonical(String? v, List<String> list) {
    final t = v?.trim() ?? '';
    if (t.isEmpty) return null;
    for (final g in list) {
      if (g.toLowerCase() == t.toLowerCase()) return g;
    }
    return t;
  }

  @override
  void dispose() {
    _title.dispose();
    _synopsis.dispose();
    super.dispose();
  }

  Future<void> _pickPoster() async {
    final pick = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    final f = pick?.files.firstOrNull;
    if (pick == null || !mounted) return;
    if (f?.bytes == null) {
      setState(() => _error = context.tr('Cette image n\'a pas pu être lue. Choisissez-en une autre, plus légère.'));
      return;
    }
    setState(() {
      _uploading = true;
      _error = null;
    });
    try {
      final ext = (f!.extension ?? '').toLowerCase();
      final id = await UploadsApi.uploadBytes(f.bytes!, contentType: ext == 'png' ? 'image/png' : (ext == 'webp' ? 'image/webp' : 'image/jpeg'));
      if (mounted) {
        setState(() {
          _posterUpload = id;
          _posterBytes = f.bytes;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = context.tr('Donnez un titre.'));
      return;
    }
    if (_posterUpload == null && (_existingPoster ?? '').isEmpty) {
      setState(() => _error = context.tr('Choisissez l\'affiche.'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final body = <String, dynamic>{
      'title': _title.text.trim(),
      'synopsis': _synopsis.text.trim().isEmpty ? null : _synopsis.text.trim(),
      'genre': _genre,
      if (!widget.creator) 'age_rating': _audience,
      // L'affiche n'est envoyée que si elle a changé : l'identifiant de l'envoi est remplacé par l'adresse du fichier côté serveur.
      if (_posterUpload != null) 'poster_url': _posterUpload,
    };
    try {
      if (_isNew) {
        final create = {...body, 'kind': _kind};
        if (widget.creator) {
          await CinemaApi.creatorCreateTitle(create);
        } else {
          await CinemaApi.createTitle(create);
        }
      } else {
        await CinemaApi.updateTitle('${widget.title!['id']}', body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = CinemaApi.message(e);
        });
      }
    }
  }

  List<DropdownMenuItem<String>> _items(List<String> list, String? current) => [
        for (final g in list) DropdownMenuItem(value: g, child: Text(context.tr(g))),
        if (current != null && !list.contains(current)) DropdownMenuItem(value: current, child: Text(current)),
      ];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final busy = _saving || _uploading;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: Text(context.tr(_isNew ? 'Nouvelle série ou nouveau film' : 'Modifier'))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, children: [
              if (_isNew) ...[
                SegmentedButton<String>(
                  segments: [ButtonSegment(value: 'series', label: Text(context.tr('Série'))), ButtonSegment(value: 'film', label: Text(context.tr('Film')))],
                  selected: {_kind},
                  onSelectionChanged: (s) => setState(() => _kind = s.first),
                ),
                const SizedBox(height: 12),
              ],
              TextField(controller: _title, maxLength: 120, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: context.tr('Titre'))),
              const SizedBox(height: 4),
              TextField(controller: _synopsis, maxLines: 4, maxLength: 2000, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(labelText: context.tr('Résumé'))),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _genre,
                isExpanded: true,
                menuMaxHeight: 360,
                decoration: InputDecoration(labelText: context.tr('Genre')),
                items: _items(kCinemaGenres, _genre),
                onChanged: busy ? null : (v) => setState(() => _genre = v),
              ),
              if (!widget.creator) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _audience,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: context.tr('Public')),
                  items: _items(kCinemaAudiences, _audience),
                  onChanged: busy ? null : (v) => setState(() => _audience = v),
                ),
              ],
              const SizedBox(height: 20),
              Text(context.tr('Affiche'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(context.tr('L\'image verticale de la série ou du film, montrée dans le catalogue. Choisissez-la dans votre galerie.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
              const SizedBox(height: 10),
              Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                SizedBox(
                  width: 84,
                  height: 118,
                  child: _posterBytes != null
                      ? ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(_posterBytes!, fit: BoxFit.cover))
                      : CinemaImage(_existingPoster, radius: 10),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _pickPoster,
                    icon: _uploading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.image_outlined),
                    label: Text(context.tr(_posterBytes != null || (_existingPoster ?? '').isNotEmpty ? 'Changer l\'affiche' : 'Choisir l\'affiche')),
                  ),
                ),
              ]),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_error!, style: TextStyle(color: c.danger, fontSize: 13, fontWeight: FontWeight.w700))),
              FilledButton(
                onPressed: busy ? null : _save,
                child: _saving ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(context.tr(_isNew ? 'Créer' : 'Enregistrer')),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
