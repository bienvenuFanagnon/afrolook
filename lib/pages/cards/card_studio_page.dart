import '../../services/authentic_video_check.dart';
import '../../services/branded_save.dart';
import '../../widgets/save_progress_dialog.dart';
import '../../services/follower_milestone.dart';
import '../../services/template_link.dart';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/tr.dart';
import '../../widgets/link_preview_card.dart';
import '../../models/model_data.dart';
import '../../providers/authProvider.dart';
import '../../theme/app_colors.dart';
import '../coins/coin_recharge_screen.dart';
import 'card_canvas.dart';
import 'card_events.dart';
import 'card_export.dart';
import 'card_flags.dart';
import 'card_flow.dart';
import 'card_guard.dart';
import 'card_models.dart';
import 'card_service.dart';
import 'card_text.dart';
import 'card_tutorial_page.dart';

/// Studio Cartes : un post (ou un brouillon) devient une carte Afrolook à enregistrer, partager ou publier.
///
/// - [compose] = false : on part d'un post existant ; les boutons sont Enregistrer, Partager, Publier.
/// - [compose] = true : on part d'un brouillon (page de création de post) ; l'écran se ferme en renvoyant un
///   [CardResult] que la page de création publie ensuite avec les règles des posts.
class CardStudioPage extends StatefulWidget {
  const CardStudioPage({super.key, required this.source, this.compose = false, this.canal, this.defiPostId, this.presetPostId, this.initialStyle, this.initialCountry, this.askLink = false, this.initialTemplate});

  final CardSource source;
  final bool compose;
  final Canal? canal;
  final String? defiPostId;

  /// Identifiant réservé au post de participation à un DÉFI : le QR code et le lien « Vote pour moi » de la carte y mènent.
  final String? presetPostId;

  /// Style et pays proposés au départ (invitation d'une fête) ; par défaut Néon et le pays de l'auteur.
  final CardStyleId? initialStyle;
  final String? initialCountry;

  /// Ouvre tout de suite la fenêtre « Depuis un lien » (carte à partir d'une vidéo ou d'une page).
  final bool askLink;

  /// Ouvre le Studio directement sur un modèle (événement, promo, annonce, citation).
  final CardTemplateId? initialTemplate;

  @override
  State<CardStudioPage> createState() => _CardStudioPageState();
}

class _CardStudioPageState extends State<CardStudioPage> {
  late CardSource _source = widget.source;
  late final CardSpec _spec;
  final GlobalKey _boundaryKey = GlobalKey();
  final TextEditingController _textCtl = TextEditingController();
  late final TextEditingController _likesCtl = TextEditingController(text: _source.likes.toString());
  late final TextEditingController _commentsCtl = TextEditingController(text: _source.comments.toString());
  late final TextEditingController _followersCtl = TextEditingController(text: _source.followers.toString());
  CardQuote _quote = CardQuote.fallback();
  int _tab = 0;

  /// Image (indice dans la source) dont le curseur de zoom règle le cadrage : la dernière touchée sur la carte.
  int? _adjIdx;
  bool _busy = false;

  /// Capture déjà réglée pour cette carte (enregistrer puis partager ne se paie qu'une fois), avec le niveau de style payé.
  bool _captureDone = false;
  bool _capturePaidPro = false;

  static const _tabs = ['Médias', 'Style', 'Modèle', 'Texte', 'Format'];

  @override
  void initState() {
    super.initState();
    _spec = CardSpec(
      style: widget.initialStyle ?? CardStyleId.neon,
      country: widget.initialCountry,
      format: CardFormat.portrait,
      imageOrder: List<int>.generate(_source.images.length.clamp(0, 3), (i) => i),
    );
    // Ouvert sur un modèle (puces « Ou commence par un modèle », « Essayer ce modèle ») : champs pré-remplis, onglet Modèle
    if (widget.initialTemplate != null) {
      _applyTemplate(widget.initialTemplate);
      _tab = _tabs.indexOf('Modèle');
    }
    _textCtl.text = _source.text;
    if (widget.defiPostId != null && widget.presetPostId != null) {
      _spec.voteText = tr('Vote pour moi');
      _spec.voteLink = cardPostLink(widget.presetPostId!);
    }
    CardGuard.enter();
    _loadQuote();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _firstUseTutorial();
      if (widget.askLink && mounted) _fromLink();
    });
  }

  @override
  void dispose() {
    _textCtl.dispose();
    _likesCtl.dispose();
    _commentsCtl.dispose();
    _followersCtl.dispose();
    for (final c in _fieldCtl.values) {
      c.dispose();
    }
    CardGuard.leave();
    super.dispose();
  }

  Future<void> _loadQuote() async {
    final q = await CardService.quote();
    if (mounted) setState(() => _quote = q);
  }

  /// Au premier usage, la visite guidée s'ouvre une fois.
  Future<void> _firstUseTutorial() async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (sp.getBool('cards_tuto_seen') == true || !mounted) return;
      await sp.setBool('cards_tuto_seen', true);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const CardTutorialPage(fromStudio: true)));
    } catch (_) {}
  }

  /// Fête nationale du pays de la personne (date locale du téléphone) : les styles drapeau sont offerts.
  late final bool _flagFreeToday = CardEvents.nationalDayCountry(_source.country ?? _meCountry(), DateTime.now()) != null;

  String? _meCountry() {
    try {
      return context.read<UserAuthProvider>().loginUserData.countryData?['countryCode'];
    } catch (_) {
      return null;
    }
  }

  bool _styleIsPro(CardStyleId s) => _quote.isPro(s) && !(_flagFreeToday && s.usesFlag);
  bool get _isPro => _styleIsPro(_spec.style);
  bool get _hasMedia => _source.images.isNotEmpty;
  void _say(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 3)));
  }

  // ── Sorties ───────────────────────────────────────────────────────────────

  /// Paie la capture si besoin, puis fabrique l'image PNG.
  Future<Uint8List?> _captureImage() async {
    final needsPay = !_captureDone || (_isPro && !_capturePaidPro);
    if (needsPay) {
      final ok = await CardFlow.commit(context, CardKind.capture, pro: _isPro, quote: _quote);
      if (!ok || !mounted) return null;
      _captureDone = true;
      _capturePaidPro = _isPro;
      _loadQuote();
    }
    await CardExport.precache(context, _source, _spec);
    return CardExport.toPng(_boundaryKey, format: _spec.format);
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await _captureImage();
      if (png == null) return;
      if (!mounted) return;
      final pseudo = context.read<UserAuthProvider>().loginUserData.pseudo;
      // une fenêtre avec une barre de progression : la personne sait quand c'est enregistré (ou pourquoi ça ne l'est pas)
      await SaveProgressDialog.run(
        context,
        doneText: tr('Ta carte est dans ta galerie (album Afrolook).'),
        task: (report) async {
          report(0.2, tr('Ajout de la signature Afrolook…'));
          // la carte enregistrée porte la signature Afrolook comme un téléchargement ; sans signature, pas de fichier
          final signed = await BrandedSave.imageBytes(png, pseudo: pseudo);
          if (signed == null) return tr('La signature Afrolook n\'a pas pu être ajoutée : réessaie dans un instant.');
          report(0.8, tr('Enregistrement dans ta galerie…'));
          final ok = await CardExport.saveToGallery(signed);
          return ok ? null : tr('Autorise l\'accès aux photos pour enregistrer la carte.');
        },
      );
    } catch (e, st) {
      _fail('save', e, st);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Erreur de création : message clair avec un court code (pour le support) et rapport envoyé à l'administration.
  void _fail(String where, Object e, StackTrace st) {
    _say('${tr('Impossible de créer la carte. Réessaie.')} (${e.runtimeType})');
    CardService.report(where, e, st, style: _spec.style.name, format: _spec.format.name, hasMedia: _hasMedia, vote: _spec.hasVote);
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final png = await _captureImage();
      if (png == null) return;
      await CardExport.share(png, text: _spec.linkFor(_source));
    } catch (e, st) {
      _say('${tr('Impossible de partager la carte. Réessaie.')} (${e.runtimeType})');
      CardService.report('share', e, st, style: _spec.style.name, format: _spec.format.name, hasMedia: _hasMedia, vote: _spec.hasVote);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Compose le résultat pour une publication : le format est ajusté à l'endroit où la carte sera publiée
  /// (Portrait 4:5 pour un post, Story 9:16 pour une chronique) afin qu'aucune image ne soit coupée dans le fil.
  Future<CardResult?> _render(CardFormat format) async {
    if (_spec.format != format) {
      setState(() => _spec.format = format);
      _say(tr('Format ajusté à {f} pour la publication.', {'f': format.label}));
      await WidgetsBinding.instance.endOfFrame;
    }
    if (!mounted) return null;
    await CardExport.precache(context, _source, _spec);
    final png = await CardExport.toPng(_boundaryKey, format: format);
    final jpeg = await CardFlow.toJpeg(png);
    return CardResult(image: jpeg, caption: _spec.hasVote ? CardFlow.voteCaption(_spec.voteText!.trim(), _spec.voteLink!) : CardFlow.postCaption(_source), pro: _isPro, format: format, sourcePostId: _source.postId, voteLink: _spec.hasVote ? _spec.voteLink : null, templateRef: TemplateRef.fromCard(_spec.style, _spec.template).code);
  }

  Future<void> _publish() async {
    if (_busy) return;
    final c = AppColors.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (ctx) {
        final cost = _quote.cost(CardKind.publish, pro: _isPro);
        Widget opt(IconData i, String t, String sub, String v) => ListTile(
              leading: Icon(i, color: c.primary),
              title: Text(t, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
              subtitle: Text(sub, style: TextStyle(color: c.textSecondary, fontSize: 12)),
              trailing: _PriceChip(cost: cost),
              onTap: () => Navigator.pop(ctx, v),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(ctx.tr('Où publier ta carte ?'), style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(ctx.tr('Mêmes règles que tes publications habituelles.'), style: TextStyle(color: c.textSecondary, fontSize: 12)),
              const SizedBox(height: 6),
              opt(Icons.add_circle_outline_rounded, ctx.tr('Publier en Chronique'), ctx.tr('Format Story · visible 24 h'), 'chronique'),
              opt(Icons.article_outlined, ctx.tr('Publier en post'), ctx.tr('Sur ton profil, avec légende'), 'post'),
              if (widget.defiPostId == null) opt(Icons.emoji_events_rounded, ctx.tr('Lancer un défi avec cette carte'), ctx.tr('Les autres participent, la communauté vote'), 'defi'),
            ]),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await _render(choice == 'chronique' ? CardFormat.story : CardFormat.portrait);
      if (r == null || !mounted) return;
      final done = choice == 'chronique'
          ? await CardFlow.publishAsChronique(context, r, _quote, caption: CardFlow.chroniqueCaption(_source))
          : await CardFlow.publishAsPost(context, r, _quote, canal: widget.canal, defiPostId: widget.defiPostId, asDefi: choice == 'defi', presetPostId: widget.presetPostId);
      if (done && mounted) Navigator.of(context).pop(true);
    } catch (e, st) {
      _fail('publish', e, st);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _loadQuote();
      }
    }
  }

  Future<void> _useCard() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final r = await _render(CardFormat.portrait);
      if (r == null || !mounted) return;
      // « Aperçu et prix » (maquette du parcours de création, 04/12/2026) : la carte finale et ce qu'elle coûte avant de continuer
      final cost = _quote.cost(CardKind.publish, pro: _isPro);
      final go = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => CardReviewPage(image: r.image, quotaLine: _quotaLine(), cost: cost, pro: _isPro),
      ));
      if (go == true && mounted) Navigator.of(context).pop(r);
    } catch (e, st) {
      _fail('use', e, st);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ── Interface ─────────────────────────────────────────────────────────────

  /// Sur le web, une capture d'écran ne peut pas être bloquée : le studio reste dans l'application.
  Widget _webGate(AppColors c) => Scaffold(
        backgroundColor: c.background,
        appBar: AppBar(backgroundColor: c.background, foregroundColor: c.textPrimary, elevation: 0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.phone_android_rounded, size: 56, color: c.primary),
              const SizedBox(height: 16),
              Text(context.tr('Le Studio Cartes est dans l\'application'), textAlign: TextAlign.center, style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(context.tr('Ouvre Afrolook sur ton téléphone pour créer, enregistrer et partager tes cartes.'), textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 14)),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    if (!CardGuard.supported) return _webGate(c);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        title: Text(context.tr(widget.compose ? 'Ma carte' : 'Carte Afrolook'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          IconButton(
            tooltip: context.tr('Comment ça marche'),
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CardTutorialPage())),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: _preview(c)),
          _quotaBanner(c),
          _tabBar(c),
          SizedBox(height: (MediaQuery.of(context).size.height * 0.27).clamp(168.0, 230.0), child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(14, 10, 14, 6), child: _panel(c))),
          _actions(c),
        ]),
      ),
    );
  }

  Widget _preview(AppColors c) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(0, -0.2), radius: 0.9, colors: [c.primary.withOpacity(0.08), Colors.transparent])),
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: DecoratedBox(
              decoration: BoxDecoration(boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.35), blurRadius: 26, offset: const Offset(0, 12))], borderRadius: BorderRadius.circular(28)),
              child: RepaintBoundary(
                key: _boundaryKey,
                child: CardCanvas(
                  source: _source,
                  spec: _spec,
                  onAdjust: (i, a) => setState(() {
                    _spec.adjusts[i] = a;
                    _adjIdx = i;
                    _captureDone = false;
                  }),
                ),
              ),
            ),
          ),
        ),
      );

  String _quotaLine() {
    final q = _quote;
    if (q.passActive) {
      final d = DateTime.fromMillisecondsSinceEpoch(q.passUntil);
      return tr('Pass Studio actif jusqu\'au {d}', {'d': '${d.day}/${d.month}'});
    }
    if (q.plan != 'free') {
      final capLeft = (q.capturesMax - q.captures).clamp(0, 999);
      final pubLeft = (q.publishesMax - q.publishes).clamp(0, 999);
      return tr('Ce mois-ci : {a} capture(s) et {b} publication(s) gratuites', {'a': capLeft, 'b': pubLeft});
    }
    if (q.trialLeft > 0) return tr('1 carte d\'essai offerte');
    if (q.adCredits > 0) return tr('{n} capture(s) gagnée(s) avec une pub', {'n': q.adCredits});
    return tr('Capture {a} 🪙 · Publication {b} 🪙', {'a': q.priceCapture, 'b': q.pricePublish});
  }

  Widget _quotaBanner(AppColors c) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
        child: Material(
          color: c.surfaceVariant,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _showPlanSheet,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(children: [
                Icon(Icons.auto_awesome_rounded, size: 16, color: c.accentText),
                const SizedBox(width: 8),
                Expanded(child: Text(_quotaLine(), style: TextStyle(color: c.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w600))),
                Text(context.tr('Détails'), style: TextStyle(color: c.accentText, fontSize: 12, fontWeight: FontWeight.w800)),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.accentText),
              ]),
            ),
          ),
        ),
      );

  void _showPlanSheet() {
    final c = AppColors.of(context);
    final q = _quote;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(ctx.tr('Mes cartes'), style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            _line(c, ctx.tr('Plan'), q.plan == 'free' ? ctx.tr('Gratuit') : 'Gold'),
            if (q.plan != 'free') ...[
              _line(c, ctx.tr('Captures ce mois-ci'), '${q.captures} / ${q.capturesMax}'),
              _line(c, ctx.tr('Publications ce mois-ci'), '${q.publishes} / ${q.publishesMax}'),
            ],
            if (q.trialLeft > 0) _line(c, ctx.tr('Carte d\'essai'), ctx.tr('1 offerte')),
            if (q.adCredits > 0) _line(c, ctx.tr('Captures gagnées avec une pub'), '${q.adCredits}'),
            _line(c, ctx.tr('Ton solde'), '${q.balance} 🪙'),
            const Divider(height: 24),
            _line(c, ctx.tr('Capture (enregistrer, partager)'), '${q.priceCapture} 🪙'),
            _line(c, ctx.tr('Publication (post ou Chronique)'), '${q.pricePublish} 🪙'),
            _line(c, ctx.tr('Style Pro en plus'), '+${q.priceProStyle} 🪙'),
            const SizedBox(height: 14),
            if (q.passActive)
              Text(ctx.tr('Ton Pass Studio est actif : tout est gratuit, styles Pro compris.'), style: TextStyle(color: c.accentText, fontWeight: FontWeight.w700))
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await _buyPass();
                  },
                  icon: const Icon(Icons.workspace_premium_rounded),
                  label: Text(ctx.tr('Pass Studio {d} jours · {p} 🪙', {'d': q.passDays, 'p': q.passPrice})),
                ),
              ),
            const SizedBox(height: 4),
            Text(ctx.tr('Captures, publications et styles Pro à volonté pendant {d} jours.', {'d': q.passDays}), style: TextStyle(color: c.textSecondary, fontSize: 12)),
          ]),
        ),
      ),
    );
  }

  Widget _line(AppColors c, String a, String b) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(a, style: TextStyle(color: c.textSecondary, fontSize: 14))),
          Text(b, style: TextStyle(color: c.accentText, fontSize: 14, fontWeight: FontWeight.w800)),
        ]),
      );

  Future<void> _buyPass() async {
    try {
      await CardService.buyPass();
      if (!mounted) return;
      context.read<UserAuthProvider>().refreshUserData();
      _say(tr('Pass Studio activé 🎉'));
      _loadQuote();
    } on CardInsufficient catch (e) {
      if (!mounted) return;
      final c = AppColors.of(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.surface,
          title: Text(ctx.tr('Il te faut {n} 🪙', {'n': e.coins})),
          content: Text(ctx.tr('Ton solde est de {b} 🪙. Recharge tes pièces pour continuer.', {'b': e.balance})),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Annuler'))),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Recharger'))),
          ],
        ),
      );
      if (ok == true && mounted) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const CoinRechargeScreen()));
        if (mounted) _loadQuote();
      }
    } catch (_) {
      _say(tr('Impossible d\'activer le pass pour le moment.'));
    }
  }

  /// Pastille de choix de la proposition : jaune en FOND quand elle est choisie (texte `onAccent`), sinon fond de surface et contour.
  Widget _pill(AppColors c, String label, bool selected, VoidCallback? onTap, {IconData? icon, TextStyle? style, double radius = 99}) => Material(
        color: selected ? c.accent : c.surfaceVariant,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius), side: BorderSide(color: selected ? c.accent : c.border)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, size: 15, color: selected ? c.onAccent : c.textSecondary), const SizedBox(width: 5)],
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: (style ?? const TextStyle(fontSize: 12.5)).copyWith(color: selected ? c.onAccent : c.textPrimary, fontWeight: selected ? FontWeight.w800 : FontWeight.w600))),
            ]),
          ),
        ),
      );

  Widget _tabBar(AppColors c) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
        child: Row(children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i == _tabs.length - 1 ? 0 : 6),
                child: _pill(c, context.tr(_tabs[i]), _tab == i, () => setState(() => _tab = i), radius: 10),
              ),
            ),
        ]),
      );

  Widget _panel(AppColors c) => switch (_tab) {
        0 => _mediaPanel(c),
        1 => _stylePanel(c),
        2 => _templatePanel(c),
        3 => _textPanel(c),
        _ => _formatPanel(c),
      };

  // ── Onglet Médias ─────────────────────────────────────────────────────────

  /// Carte « lien » : on colle l'adresse d'une vidéo ou d'une page (YouTube, TikTok, Instagram, Facebook, site) ; le titre,
  /// l'image et l'auteur remplissent la carte, et le QR mène à ce lien.
  Future<void> _fromLink() async {
    final c = AppColors.of(context);
    final ctl = TextEditingController();
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final clip = firstLinkIn(data?.text);
      if (clip != null) ctl.text = clip;
    } catch (_) {}
    if (!mounted) return;
    final url = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(ctx.tr('Carte à partir d\'un lien'), style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(ctx.tr('Colle le lien d\'une vidéo YouTube, TikTok, Instagram, Facebook ou d\'une page web. Le titre et l\'image remplissent la carte, et son QR code ouvre ce lien.'), style: TextStyle(color: c.textSecondary, fontSize: 13, height: 1.4)),
          const SizedBox(height: 12),
          TextField(
            controller: ctl,
            autofocus: true,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              hintText: 'https://…',
              isDense: true,
              filled: true,
              fillColor: c.surfaceVariant,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              suffixIcon: IconButton(
                icon: const Icon(Icons.content_paste_rounded),
                onPressed: () async {
                  final d = await Clipboard.getData(Clipboard.kTextPlain);
                  if (d?.text != null) ctl.text = d!.text!.trim();
                },
              ),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, firstLinkIn(v)),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: () => Navigator.pop(ctx, firstLinkIn(ctl.text)), child: Text(ctx.tr('Créer l\'aperçu'))),
          ),
        ]),
      ),
    );
    if (url == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final p = await LinkPreviewService.fetch(url, forCard: true);
      if (!mounted) return;
      if (p == null) {
        _say(tr('Aucun aperçu pour ce lien : essaie un autre lien.'));
        return;
      }
      final title = (p['title'] ?? '').toString().trim();
      final site = (p['siteName'] ?? '').toString().trim();
      final author = (p['author'] ?? '').toString().trim();
      final image = (p['image'] ?? '').toString();
      final text = title.isNotEmpty ? title : (p['description'] ?? '').toString();
      setState(() {
        _source = CardSource(
          pseudo: _source.pseudo,
          avatar: _source.avatar,
          verified: _source.verified,
          text: text,
          images: image.isNotEmpty ? [CachedNetworkImageProvider(image)] : const [],
          isVideo: p['isVideo'] == true && image.isNotEmpty,
          date: _source.date,
          followers: _source.followers,
          profileId: _source.profileId,
          country: _source.country,
          credit: [site, author].where((e) => e.isNotEmpty).join(' · '),
          externalLink: (p['url'] ?? url).toString(),
        );
        _textCtl.text = text;
        _spec.imageOrder = image.isNotEmpty ? [0] : <int>[];
        _spec.layout = CardLayout.single;
        _spec.showStats = false; // une vidéo d'ailleurs n'a pas de j'aime Afrolook : la personne peut les réactiver et écrire ses chiffres
        _spec.adjusts.clear();
        _captureDone = false;
        _tab = 0;
      });
    } catch (e) {
      _say(tr('Impossible de lire ce lien pour le moment. Vérifie l\'adresse et ta connexion.'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addImages() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 88, maxWidth: 1600, maxHeight: 1600, limit: CardSpec.maxImages);
    if (picked.isEmpty || !mounted) return;
    // photos de la galerie : même contrôle d'authenticité que partout (marque d'un autre réseau, contenu explicite)
    for (final x in picked.take(CardSpec.maxImages)) {
      if (!await AuthenticVideoCheck.gateImage(context, x.path, allowClaim: false) || !mounted) return;
    }
    final bytes = <Uint8List>[for (final x in picked.take(CardSpec.maxImages)) await x.readAsBytes()];
    setState(() {
      _source = _source.copyWith(images: [for (final b in bytes) MemoryImage(b)]);
      _spec.imageOrder = List<int>.generate(bytes.length.clamp(0, 3), (i) => i);
      _captureDone = false;
    });
  }

  ButtonStyle _outStyle(AppColors c) => OutlinedButton.styleFrom(foregroundColor: c.textPrimary, side: BorderSide(color: c.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));

  Widget _mediaPanel(AppColors c) {
    final imgs = _source.images;
    if (imgs.isEmpty) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr(widget.compose ? 'Ajoute jusqu\'à 4 images à ta carte (facultatif).' : 'Ce post n\'a pas d\'image : la carte est un texte mis en forme.'), style: TextStyle(color: c.textSecondary, height: 1.4)),
        if (widget.compose) ...[
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 6, children: [
            OutlinedButton.icon(style: _outStyle(c), onPressed: _addImages, icon: const Icon(Icons.add_photo_alternate_rounded), label: Text(context.tr('Ajouter des images'))),
            OutlinedButton.icon(style: _outStyle(c), onPressed: _fromLink, icon: const Icon(Icons.link_rounded), label: Text(context.tr('Depuis un lien'))),
          ]),
        ],
      ]);
    }
    final multi = imgs.length > 1 && !_source.isVideo;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (multi)
        Text(context.tr('Touche pour choisir (4 max). Les chiffres donnent l\'ordre.'), style: TextStyle(color: c.textSecondary, fontSize: 12)),
      if (multi) const SizedBox(height: 8),
      if (multi)
        SizedBox(
          height: 58,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: imgs.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final pos = _spec.imageOrder.indexOf(i);
              final on = pos >= 0;
              return GestureDetector(
                onTap: () => setState(() {
                  if (on) {
                    if (_spec.imageOrder.length > 1) _spec.imageOrder.remove(i);
                  } else if (_spec.imageOrder.length < CardSpec.maxImages) {
                    _spec.imageOrder.add(i);
                  } else {
                    _say(tr('4 images au maximum.'));
                  }
                  _captureDone = false;
                }),
                child: Opacity(
                  opacity: on ? 1 : 0.5,
                  child: Container(
                    width: 58,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(9), border: Border.all(color: on ? c.accent : Colors.transparent, width: 2)),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(fit: StackFit.expand, children: [
                      Image(image: imgs[i], fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Colors.black26)),
                      if (on)
                        Positioned(right: 3, top: 3, child: CircleAvatar(radius: 8, backgroundColor: c.accent, child: Text('${pos + 1}', style: TextStyle(color: c.onAccent, fontSize: 10, fontWeight: FontWeight.w800)))),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
      if (multi && _spec.imageOrder.length > 1) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 8, children: [
          for (final l in CardLayout.values)
            _pill(c, context.tr(l.label), _spec.layout == l, () => setState(() => _spec.layout = l)),
        ]),
      ],
      if (!_source.isVideo) ..._zoomControls(c),
      if (!multi)
        Text(
          _source.isVideo
              ? context.tr('Vidéo : la carte montre l\'image de couverture avec un bouton lecture, et le QR ouvre la vidéo dans Afrolook.')
              : context.tr('L\'image est montrée en entier : les bords sont remplis par un flou, jamais par un recadrage.'),
          style: TextStyle(color: c.textSecondary, height: 1.4, fontSize: 13),
        ),
      if (widget.compose) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 4, children: [
          TextButton.icon(style: TextButton.styleFrom(foregroundColor: c.textPrimary), onPressed: _addImages, icon: const Icon(Icons.swap_horiz_rounded, size: 18), label: Text(context.tr('Changer les images'))),
          TextButton.icon(style: TextButton.styleFrom(foregroundColor: c.textPrimary), onPressed: _fromLink, icon: const Icon(Icons.link_rounded, size: 18), label: Text(context.tr('Depuis un lien'))),
        ]),
      ],
    ]);
  }

  /// Zoom et recentrage de l'image réglée (la dernière touchée sur la carte, sinon la première retenue).
  List<Widget> _zoomControls(AppColors c) {
    final order = _spec.imageOrder.isEmpty ? [0] : _spec.imageOrder;
    final idx = (_adjIdx != null && order.contains(_adjIdx)) ? _adjIdx! : order.first;
    final cur = _spec.adjusts[idx] ?? const ImageAdjust();
    return [
      const SizedBox(height: 10),
      Row(children: [
        Icon(Icons.zoom_in_rounded, size: 20, color: c.textSecondary),
        Expanded(
          child: Slider(
            value: cur.zoom.clamp(ImageAdjust.minZoom, ImageAdjust.maxZoom).toDouble(),
            min: ImageAdjust.minZoom,
            max: ImageAdjust.maxZoom,
            onChanged: (v) => setState(() {
              _spec.adjusts[idx] = cur.copyWith(zoom: v).clamped();
              _adjIdx = idx;
              _captureDone = false;
            }),
          ),
        ),
        Text('${(cur.zoom * 100).round()} %', style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
        IconButton(
          tooltip: context.tr('Recentrer'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.center_focus_strong_rounded),
          onPressed: cur.isDefault ? null : () => setState(() {
            _spec.adjusts.remove(idx);
            _captureDone = false;
          }),
        ),
      ]),
      Text(context.tr('Pince ou glisse l\'image directement sur la carte pour l\'agrandir et la placer. Double-tape pour recentrer.'), style: TextStyle(color: c.textSecondary, fontSize: 12, height: 1.35)),
    ];
  }

  // ── Onglet Modèle ─────────────────────────────────────────────────────────

  final Map<String, TextEditingController> _fieldCtl = {};

  TextEditingController _ctlFor(String key) => _fieldCtl.putIfAbsent(key, () => TextEditingController(text: _spec.fields[key] ?? ''));

  /// Choisit un modèle (ou aucun) : ses champs sont pré-remplis avec un exemple modifiable.
  void _applyTemplate(CardTemplateId? t) {
    _spec.template = t;
    _spec.fields.clear();
    for (final c in _fieldCtl.values) {
      c.dispose();
    }
    _fieldCtl.clear();
    if (t != null) {
      for (final f in t.fields) {
        _spec.fields[f.key] = tr(f.example);
      }
      // carte de visite : le nom de la personne est déjà connu
      if (t.isCreator && _source.pseudo.isNotEmpty) _spec.fields['name'] = _source.pseudo;
      // remerciement : le nombre d'abonnés atteint (le dernier palier franchi) et la signature sont déjà connus
      if (t.isThanks) {
        final m = FollowerMilestone.reached(_source.followers);
        if (m != null) _spec.fields['count'] = FollowerMilestone.format(m);
        if (_source.pseudo.isNotEmpty) _spec.fields['from'] = '${tr('Avec tout mon cœur')}, ${_source.pseudo}';
      }
    }
    _captureDone = false;
    _syncTemplateText();
  }

  /// La légende de la publication reprend les champs du modèle.
  void _syncTemplateText() {
    if (_spec.template == null) return;
    _source = _source.copyWith(text: _spec.templateSummary());
  }

  Widget _templatePanel(AppColors c) {
    final t = _spec.template;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('Choisis un modèle : tu remplis les champs, le style de ta carte reste le tien.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.35)),
      const SizedBox(height: 8),
      Wrap(spacing: 8, runSpacing: 4, children: [
        _pill(c, context.tr('Aucun modèle'), t == null, () => setState(() => _applyTemplate(null))),
        for (final m in CardTemplateId.values) _pill(c, context.tr(m.label), t == m, () => setState(() => _applyTemplate(m)), icon: m.icon),
      ]),
      if (t != null) ...[
        const SizedBox(height: 12),
        for (final f in t.fields)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TextField(
              controller: _ctlFor(f.key),
              maxLength: f.max,
              minLines: 1,
              maxLines: f.lines,
              style: TextStyle(color: c.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                isDense: true,
                counterText: '',
                labelText: context.tr(f.label),
                prefixIcon: Icon(f.icon, size: 18, color: c.textSecondary),
                filled: true,
                fillColor: c.surfaceVariant,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
              ),
              onChanged: (v) => setState(() {
                _spec.fields[f.key] = v;
                _syncTemplateText();
                _captureDone = false;
              }),
            ),
          ),
        if (t.hasLink)
          TextField(
            controller: _ctlFor('link'),
            keyboardType: TextInputType.url,
            style: TextStyle(color: c.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              labelText: context.tr('Lien (facultatif, le QR code l\'ouvre)'),
              hintText: 'https://…',
              prefixIcon: Icon(Icons.link_rounded, size: 18, color: c.textSecondary),
              filled: true,
              fillColor: c.surfaceVariant,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
            ),
            onChanged: (v) => setState(() {
              _spec.fields['link'] = v;
              _captureDone = false;
            }),
          ),
        const SizedBox(height: 4),
        Text(context.tr('Ajoute une image dans l\'onglet Médias si tu veux une affiche avec photo.'), style: TextStyle(color: c.textSecondary, fontSize: 12)),
      ],
    ]);
  }

  // ── Onglet Style ──────────────────────────────────────────────────────────

  late CardPack _pack = _spec.style.pack;

  /// Mini-carte du style, dessinée par le vrai moteur (une pastille ne peut donc pas mentir sur le rendu).
  Widget _thumb(AppColors c, CardStyleId s) {
    final on = _spec.style == s;
    final pro = _styleIsPro(s);
    final sample = CardSource(pseudo: _source.pseudo, avatar: _source.avatar, verified: _source.verified, text: 'Ton texte ici', likes: 1200, comments: 86, country: _source.country, postId: _source.postId, profileId: _source.profileId, date: _source.date);
    return GestureDetector(
      onTap: () => setState(() => _spec.style = s),
      child: Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Column(children: [
          Container(
            width: 70,
            height: 88,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: on ? c.accent : Colors.transparent, width: 3)),
            padding: const EdgeInsets.all(2),
            child: Stack(fit: StackFit.expand, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: IgnorePointer(child: FittedBox(fit: BoxFit.cover, alignment: Alignment.topCenter, child: CardCanvas(source: sample, spec: CardSpec(style: s, country: _spec.country, country2: _spec.country2, showFollowers: false), text: 'Ton texte ici'))),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  margin: const EdgeInsets.all(3),
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: pro ? c.accent : c.primary, borderRadius: BorderRadius.circular(5)),
                  child: Text(pro ? '+${_quote.priceProStyle} 🪙' : tr('INCLUS'), style: TextStyle(color: pro ? c.onAccent : c.onPrimary, fontSize: 8.5, fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 4),
          Text(context.tr(s.label), style: TextStyle(color: on ? c.textPrimary : c.textSecondary, fontSize: 11, fontWeight: on ? FontWeight.w800 : FontWeight.w500)),
        ]),
      ),
    );
  }

  /// Choix du pays d'un style « drapeau » : feuille de recherche parmi tous les pays.
  Future<void> _pickCountry({required bool second}) async {
    final c = AppColors.of(context);
    final all = CardFlags.all();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (ctx) {
        var q = '';
        return StatefulBuilder(builder: (ctx, setM) {
          final list = all.where((e) => e.name.toLowerCase().contains(q.toLowerCase()) || e.code.toLowerCase() == q.toLowerCase()).toList();
          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(ctx).size.height * 0.75,
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: TextField(
                    autofocus: false,
                    style: TextStyle(color: c.textPrimary),
                    decoration: InputDecoration(prefixIcon: const Icon(Icons.search_rounded), hintText: ctx.tr('Chercher un pays'), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                    onChanged: (v) => setM(() => q = v),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: Container(width: 36, height: 24, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), border: Border.all(color: c.border)), child: CardFlag(list[i].code)),
                      title: Text(list[i].name, style: TextStyle(color: c.textPrimary)),
                      onTap: () => Navigator.pop(ctx, list[i].code),
                    ),
                  ),
                ),
              ]),
            ),
          );
        });
      },
    );
    if (chosen == null || !mounted) return;
    await CardFlags.load(chosen);
    setState(() {
      if (second) {
        _spec.country2 = chosen;
      } else {
        _spec.country = chosen;
      }
    });
  }

  Widget _countryRow(AppColors c) {
    final flags = CardFlags.flagsOf(_source, _spec);
    Widget chip(int i) => ActionChip(
          avatar: Container(width: 26, height: 18, clipBehavior: Clip.antiAlias, decoration: BoxDecoration(borderRadius: BorderRadius.circular(2)), child: CardFlag(flags[i])),
          label: Text(CardFlags.name(flags[i])),
          onPressed: () => _pickCountry(second: i == 1),
          visualDensity: VisualDensity.compact,
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(spacing: 6, runSpacing: 2, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(context.tr('Pays') + ' :', style: TextStyle(color: c.textSecondary, fontSize: 13)),
        chip(0),
        if (flags.length > 1) ...[Text('×', style: TextStyle(color: c.textSecondary)), chip(1)],
      ]),
    );
  }

  Widget _stylePanel(AppColors c) {
    Widget toggle(String label, bool v, ValueChanged<bool> f) => _pill(c, label, v, () => setState(() => f(!v)));

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 38,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final p in CardPack.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _pill(c, context.tr(p.label), _pack == p, () => setState(() => _pack = p), radius: 10),
            ),
        ]),
      ),
      const SizedBox(height: 8),
      SizedBox(height: 118, child: ListView(scrollDirection: Axis.horizontal, children: [for (final s in _pack.styles) _thumb(c, s)])),
      if ((_quote.promoFlagCountry != null || _flagFreeToday) && _pack == CardPack.drapeaux)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: c.primary.withOpacity(0.14), borderRadius: BorderRadius.circular(10)),
          child: Text('🎉 ${context.tr('C\'est la fête nationale : les styles drapeau sont offerts aujourd\'hui !')}', style: TextStyle(color: c.textPrimary, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      if (_spec.style.usesFlag) _countryRow(c),
      Wrap(spacing: 8, runSpacing: 6, children: [
        toggle(context.tr('Pseudo'), _spec.showAuthor, (v) => _spec.showAuthor = v),
        toggle(context.tr('J\'aime · commentaires'), _spec.showStats, (v) => _spec.showStats = v),
        toggle(context.tr('Abonnés'), _spec.showFollowers, (v) => _spec.showFollowers = v),
        toggle(context.tr('Date'), _spec.showDate, (v) => _spec.showDate = v),
      ]),
      if (_spec.showStats || _spec.showFollowers) ...[
        const SizedBox(height: 10),
        Text(context.tr('Chiffres affichés sur la carte (modifiables)'), style: TextStyle(color: c.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Row(children: [
          if (_spec.showStats) ...[
            Expanded(child: _statField(c, context.tr('J\'aime'), Icons.favorite_rounded, _likesCtl, _source.likes, (v) => _spec.likesText = v)),
            const SizedBox(width: 8),
            Expanded(child: _statField(c, context.tr('Commentaires'), Icons.chat_bubble_rounded, _commentsCtl, _source.comments, (v) => _spec.commentsText = v)),
          ],
          if (_spec.showStats && _spec.showFollowers) const SizedBox(width: 8),
          if (_spec.showFollowers) Expanded(child: _statField(c, context.tr('Abonnés'), Icons.people_alt_rounded, _followersCtl, _source.followers, (v) => _spec.followersText = v)),
        ]),
      ],
    ]);
  }

  /// Champ d'un chiffre de la carte : vide ou égal au vrai chiffre = valeur réelle ; sinon le texte saisi (« 12k », « 1,2 M », « 350 »).
  Widget _statField(AppColors c, String label, IconData icon, TextEditingController ctl, int real, void Function(String?) set) => TextField(
        controller: ctl,
        keyboardType: TextInputType.text,
        maxLength: 8,
        style: TextStyle(color: c.textPrimary, fontSize: 14, fontWeight: FontWeight.w700),
        decoration: InputDecoration(
          isDense: true,
          counterText: '',
          labelText: label,
          prefixIcon: Icon(icon, size: 16, color: c.textSecondary),
          prefixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 30),
          filled: true,
          fillColor: c.surfaceVariant,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
        ),
        onChanged: (v) => setState(() {
          set(v.trim() == real.toString() ? null : v);
          _captureDone = false;
        }),
      );

  // ── Onglet Texte ──────────────────────────────────────────────────────────

  Widget _textPanel(AppColors c) {
    if (_spec.template != null) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(context.tr('Cette carte utilise un modèle : son texte se remplit dans l\'onglet Modèle.'), style: TextStyle(color: c.textSecondary, height: 1.4)),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: () => setState(() { _applyTemplate(null); _source = _source.copyWith(text: _textCtl.text); }), icon: const Icon(Icons.edit_note_rounded), label: Text(context.tr('Revenir au texte libre'))),
      ]);
    }
    final body = separateTags(_source.text).body;
    final sentences = splitSentences(body);
    final budget = cardCharBudget(_spec.format, hasMedia: _spec.imageOrder.isNotEmpty && _hasMedia);
    final cut = cardText(_source.text, _spec, hasMedia: _hasMedia);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextField(
        controller: _textCtl,
        minLines: 2,
        maxLines: 4,
        style: TextStyle(color: c.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          isDense: true,
          hintText: context.tr('Le texte de ta carte'),
          filled: true,
          fillColor: c.surfaceVariant,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c.border)),
        ),
        onChanged: (v) => setState(() {
          _source = _source.copyWith(text: v);
          _spec.pickedSentences.clear();
          _captureDone = false;
        }),
      ),
      const SizedBox(height: 6),
      Text(
        cut.truncated
            ? context.tr('Texte coupé proprement ({n} caractères au maximum) : « Lire la suite » est ajouté.', {'n': budget})
            : context.tr('Le texte tient en entier ({n} caractères au maximum sur ce format).', {'n': budget}),
        style: TextStyle(color: cut.truncated ? c.warning : c.textSecondary, fontSize: 12),
      ),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        _pill(c, context.tr('Début'), _spec.textMode == CardTextMode.start, () => setState(() => _spec.textMode = CardTextMode.start)),
        if (sentences.length > 1) _pill(c, context.tr('Choisir les phrases'), _spec.textMode == CardTextMode.pick, () => setState(() => _spec.textMode = CardTextMode.pick)),
      ]),
      if (_spec.textMode == CardTextMode.pick && sentences.length > 1) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < sentences.length; i++)
            _pill(
              c,
              sentences[i].length > 34 ? '${sentences[i].substring(0, 34)}…' : sentences[i],
              _spec.pickedSentences.contains(i),
              () => setState(() => _spec.pickedSentences.contains(i) ? _spec.pickedSentences.remove(i) : _spec.pickedSentences.add(i)),
              style: const TextStyle(fontSize: 12),
            ),
        ]),
      ],
      const SizedBox(height: 10),
      Text(context.tr('Police'), style: TextStyle(color: c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
      const SizedBox(height: 4),
      Wrap(spacing: 8, children: [
        for (final f in CardFont.values)
          _pill(c, f == CardFont.auto ? context.tr('Du style') : f.label, _spec.font == f, () => setState(() => _spec.font = f), style: TextStyle(fontFamily: f.family, fontSize: 12.5)),
      ]),
    ]);
  }

  // ── Onglet Format ─────────────────────────────────────────────────────────

  static const _voteTexts = ['Vote pour moi', 'Soutiens-moi', 'Je compte sur ton vote', 'Vote et fais-moi gagner'];

  /// Mention de vote d'une carte de participation à un DÉFI : activable, et choix de la phrase.
  Widget _votePanel(AppColors c) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: c.surfaceVariant, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.how_to_vote_rounded, size: 20, color: c.accentText),
            const SizedBox(width: 8),
            Expanded(child: Text(context.tr('Mention « Vote pour moi » et QR code'), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 14))),
            Switch(
              value: _spec.hasVote,
              onChanged: (on) => setState(() {
                _spec.voteText = on ? context.tr(_voteTexts.first) : '';
                _captureDone = false;
              }),
            ),
          ]),
          Text(context.tr('Quand tu partages ta carte sur un autre réseau, on scanne le QR code ou on ouvre le lien de ton post pour voter dans Afrolook.'), style: TextStyle(color: c.textSecondary, fontSize: 12.5, height: 1.4)),
          if (_spec.hasVote) ...[
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final t in _voteTexts)
                _pill(c, context.tr(t), (_spec.voteText ?? '').trim() == context.tr(t), () => setState(() {
                      _spec.voteText = context.tr(t);
                      _captureDone = false;
                    })),
            ]),
          ],
        ]),
      );

  Widget _formatPanel(AppColors c) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.defiPostId != null && widget.presetPostId != null) _votePanel(c),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final f in CardFormat.values) _pill(c, f.label, _spec.format == f, () => setState(() => _spec.format = f)),
        ]),
        const SizedBox(height: 10),
        Text(
          context.tr('Portrait 4:5 s\'affiche sans être coupé dans le fil ; Story 9:16 est le format des chroniques. Le cadre média se règle tout seul pour ne rien couper.'),
          style: TextStyle(color: c.textSecondary, fontSize: 13, height: 1.4),
        ),
      ]);

  // ── Boutons d'action ──────────────────────────────────────────────────────

  static const _btnPad = WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8, vertical: 12));
  static const _btnText = WidgetStatePropertyAll(TextStyle(fontSize: 13, fontWeight: FontWeight.w800));

  Widget _actions(AppColors c) {
    Widget btn(IconData i, String label, CardCost? cost, VoidCallback f, {bool primary = false, String? done}) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: double.infinity,
                child: (primary
                    ? FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent, disabledBackgroundColor: c.surfaceVariant, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))).copyWith(padding: _btnPad, textStyle: _btnText), onPressed: _busy ? null : f, icon: Icon(i, size: 16), label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)))
                    : OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: c.textPrimary, side: BorderSide(color: c.border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))).copyWith(padding: _btnPad, textStyle: _btnText), onPressed: _busy ? null : f, icon: Icon(i, size: 16), label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)))),
              ),
              const SizedBox(height: 3),
              Text(done ?? (cost == null ? '' : cost.label), style: TextStyle(color: (done != null || (cost?.free ?? false)) ? c.primary : c.accentText, fontSize: 11.5, fontWeight: FontWeight.w800)),
            ]),
          ),
        );

    final capDone = _captureDone && (!_isPro || _capturePaidPro);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
      decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.border.withOpacity(0.5)))),
      child: Row(children: [
        if (widget.compose) ...[
          // Carte neuve (sans post de départ) : on peut aussi l'enregistrer ou la partager avant de l'utiliser.
          // Pour la participation à un défi, le lien « Vote pour moi » mène à un post pas encore publié : pas de partage avant.
          if (widget.presetPostId == null) ...[
            btn(Icons.download_rounded, context.tr('Enregistrer'), _quote.cost(CardKind.capture, pro: _isPro), _save, done: capDone ? tr('Déjà réglé') : null),
            btn(Icons.ios_share_rounded, context.tr('Partager'), _quote.cost(CardKind.capture, pro: _isPro), _share, done: capDone ? tr('Déjà réglé') : null),
          ],
          btn(Icons.check_circle_rounded, context.tr('Utiliser cette carte'), _quote.cost(CardKind.publish, pro: _isPro), _useCard, primary: true),
        ] else ...[
          btn(Icons.download_rounded, context.tr('Enregistrer'), _quote.cost(CardKind.capture, pro: _isPro), _save, done: capDone ? tr('Déjà réglé') : null),
          btn(Icons.ios_share_rounded, context.tr('Partager'), _quote.cost(CardKind.capture, pro: _isPro), _share, done: capDone ? tr('Déjà réglé') : null),
          btn(Icons.rocket_launch_rounded, context.tr('Publier'), _quote.cost(CardKind.publish, pro: _isPro), _publish, primary: true),
        ],
      ]),
    );
  }
}

class _PriceChip extends StatelessWidget {
  const _PriceChip({required this.cost});
  final CardCost cost;
  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: (cost.free ? c.primary : c.accent).withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
      child: Text(cost.label, style: TextStyle(color: cost.free ? c.primary : c.accentText, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}

/// « Aperçu et prix » d'une carte (maquette du parcours de création, écran 5) : l'aperçu final, ce qu'il reste de gratuit ce mois-ci
/// et le prix (gratuit selon le quota, sinon en pièces) avant de continuer vers le formulaire final. Clair et sombre.
class CardReviewPage extends StatelessWidget {
  const CardReviewPage({super.key, required this.image, required this.quotaLine, required this.cost, required this.pro});

  final Uint8List image;
  final String quotaLine;
  final CardCost cost;
  final bool pro;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget line(String a, String b, {bool strong = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(child: Text(a, style: TextStyle(color: c.textSecondary, fontSize: 14))),
            Text(b, style: TextStyle(color: strong ? c.accentText : c.textPrimary, fontSize: 14, fontWeight: FontWeight.w800)),
          ]),
        );
    return Scaffold(
      key: const ValueKey('card_review_page'),
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        foregroundColor: c.textPrimary,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.chevron_left_rounded, size: 30), onPressed: () => Navigator.pop(context, false)),
        title: Text(context.tr('Ta carte'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.black.withOpacity(.25), blurRadius: 22, offset: const Offset(0, 10))]),
                  child: ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.memory(image, fit: BoxFit.contain)),
                ),
              ),
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border)),
            child: Column(children: [
              line(context.tr('Ce mois-ci'), quotaLine),
              if (pro) line(context.tr('Style Pro'), context.tr('Oui')),
              line(context.tr('Prix de cette carte'), cost.free ? context.tr('Gratuit') : '${cost.coins} 🪙', strong: true),
              if (cost.free) Align(alignment: Alignment.centerLeft, child: Text(cost.reason, style: TextStyle(color: c.textSecondary, fontSize: 12))),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                key: const ValueKey('card_review_continue'),
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                child: Text(context.tr('Continuer'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

