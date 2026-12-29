import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/authProvider.dart';
import 'ad_config.dart';
import 'ad_gate.dart';
import 'admob_native_pool.dart';
import 'admob_service.dart';
import 'admob_widgets.dart';
import 'ad_banner.dart';
import 'appodeal_service.dart';
import 'appodeal_widgets.dart';
import 'music_ads.dart';

/// Emplacement publicitaire : pub Afrolook ou pub du réseau, jamais les deux.
///
/// Bannières et grand format : Appodeal (médiation, AdMob médié) quand `AppConfig/ads.bannerProvider` vaut `appodeal` (par défaut), sinon AdMob
/// en direct. Pubs natives : AdMob en direct. Un seul fournisseur est actif à la fois sur un emplacement.
///
/// - Réseau possible : le réseau, toujours en priorité (fil, détails, commentaires, listes, chroniques…).
/// - Une seule des deux disponible : celle-là.
/// - AdMob ne charge pas : repli sur la pub Afrolook ; sinon rien (aucun trou dans la page).
/// - Aucun utilisateur Gold (admin excepté) ne voit de pub (voir [AdGate.userSeesAds]).
enum AdSlotKind {
  /// Fil d'actualité : pub native moyenne.
  feed,
  /// Page de détail : bannière adaptative.
  detail,
  /// Page de détail : grand format 300×250.
  detailMrec,
  /// Commentaires : petite pub native.
  comments,
  /// Listes (profils, services, défis…) : petite pub native.
  list,
  /// Liste des conversations : petite pub native.
  chatList,
  /// Fil d'un groupe : petite pub native entre deux messages.
  groupFeed,
  /// Groupe gratuit : bannière adaptative fixe au-dessus de la saisie.
  groupBanner,
  /// Page Musique : bannière sous la liste (emplacement AdMob dédié).
  musicBanner,
  /// Page Musique : pub native entre les titres (emplacement AdMob dédié).
  musicList,
}

class AdSlot extends StatefulWidget {
  const AdSlot({Key? key, required this.kind, required this.own, this.admobFirst = false, this.allowOwn = true, this.appodealOnly = false}) : super(key: key);
  final AdSlotKind kind;

  /// Appodeal seulement (Cartoon Cinéma, décision du 22/11/2026) : bannière Appodeal, ou grand format pour [AdSlotKind.detailMrec], y compris
  /// aux emplacements natifs (le paquet Appodeal n'affiche pas de natives). Ni AdMob en direct ni pub Afrolook ; rien si Appodeal n'a rien.
  final bool appodealOnly;

  ///  : jamais de pub Afrolook sur cet emplacement, seulement AdMob / Appodeal (page des tâches rémunérées) ; rien si les réseaux n'ont rien.
  final bool allowOwn;

  /// AdMob en priorité ; la pub Afrolook ne s'affiche que si AdMob n'est pas disponible ou ne charge pas.
  final bool admobFirst;

  /// Construit la pub Afrolook de cet emplacement (ex. `() => const AfrolookInlineAd()`).
  final Widget Function() own;

  @override
  State<AdSlot> createState() => _AdSlotState();

  /// Un réseau (Appodeal ou AdMob) peut-il servir un grand format ou une bannière maintenant ? Mêmes règles que l'emplacement lui-même ; sert à la carte pub
  /// au milieu des vidéos (29/12/2026 : AdMob / Appodeal d'abord, Afrolook Ads en repli). Seulement [AdSlotKind.detailMrec] et [AdSlotKind.detail].
  static bool networkReady(UserAuthProvider auth, AdSlotKind kind) {
    final user = auth.loginUserData;
    if (!AdGate.userSeesAds(user)) return false;
    final c = AdConfig.current;
    final enabled = kind == AdSlotKind.detailMrec ? c.detailMrec : kind == AdSlotKind.detail ? c.detailBanner : false;
    if (!enabled) return false;
    return AppodealService.bannersViaAppodeal ? (AdGate.canShowAdmob(user) && AppodealService.ready.value) : AdGate.canShowType(user, 'banner');
  }
}

enum _Mode { own, admob, none }

class _AdSlotState extends State<AdSlot> {
  _Mode? _mode;
  bool _admobFailed = false;

  bool _kindEnabled() {
    final c = AdConfig.current;
    switch (widget.kind) {
      case AdSlotKind.feed:
        return true;
      case AdSlotKind.detail:
        return c.detailBanner;
      case AdSlotKind.detailMrec:
        return c.detailMrec;
      case AdSlotKind.comments:
        return c.commentsNative;
      case AdSlotKind.list:
        return c.listsNative;
      case AdSlotKind.chatList:
        return c.chatListNative;
      case AdSlotKind.groupFeed:
        return c.groupsNative;
      case AdSlotKind.groupBanner:
        return c.groupsBanner;
      case AdSlotKind.musicBanner:
        return c.musicBanner;
      case AdSlotKind.musicList:
        return c.musicNative;
    }
  }

  String get _type => (widget.kind == AdSlotKind.detail ||
          widget.kind == AdSlotKind.detailMrec ||
          widget.kind == AdSlotKind.groupBanner ||
          widget.kind == AdSlotKind.musicBanner)
      ? 'banner'
      : 'native';

  /// Cet emplacement est-il une bannière confiée à Appodeal ?
  bool get _viaAppodeal => _type == 'banner' && AppodealService.bannersViaAppodeal;

  _Mode _decide(UserAuthProvider auth) {
    final user = auth.loginUserData;
    if (!AdGate.userSeesAds(user)) return _Mode.none;
    if (widget.appodealOnly) {
      final ok = !_admobFailed && _kindEnabled() && AppodealService.supported && AppodealService.ready.value && AdGate.canShowAdmob(user);
      return ok ? _Mode.admob : _Mode.none;
    }
    final ownAvailable = widget.allowOwn && auth.advertisements.isNotEmpty;
    // Bannière Appodeal : mêmes règles d'accès que les autres pubs, mais pas d'identifiant AdMob requis ; tant qu'Appodeal n'est pas prêt, pub Afrolook
    final admobOk = !_admobFailed && _kindEnabled() &&
        (_viaAppodeal ? (AdGate.canShowAdmob(user) && AppodealService.ready.value) : AdGate.canShowType(user, _type));
    // AdMob d'abord, partout : la pub Afrolook ne passe que si AdMob n'est pas disponible
    // (désactivé, pas encore chargé, comptes neufs, pas de bloc d'annonce) ou ne charge pas.
    if (admobOk) return _Mode.admob;
    return ownAvailable ? _Mode.own : _Mode.none;
  }

  @override
  void initState() {
    super.initState();
    // Une pub native de plus se prépare dès qu'un emplacement apparaît : le suivant s'affichera sans attente
    if (_type == 'native' && !widget.appodealOnly) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) AdmobNativePool.warmUpWhenReady(context, context.read<UserAuthProvider>().loginUserData, small: widget.kind != AdSlotKind.feed);
      });
    }
  }

  void _onAdmobFailed() {
    if (!mounted) return;
    setState(() {
      _admobFailed = true;
      _mode = null; // redécide : repli sur la pub Afrolook
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<UserAuthProvider>();
    AdmobService.ensureInit();
    return ListenableBuilder(
      listenable: Listenable.merge([AdmobService.ready, AppodealService.ready]),
      builder: (context, _) {
        // Redécide tant que rien n'est affiché (pubs Afrolook ou SDK arrivés après coup)
        if (_mode == null || _mode == _Mode.none) _mode = _decide(auth);
        switch (_mode!) {
          case _Mode.own:
            return widget.own();
          case _Mode.admob:
            if (widget.appodealOnly) {
              return AppodealBannerWidget(mrec: widget.kind == AdSlotKind.detailMrec, onFailed: _onAdmobFailed);
            }
            switch (widget.kind) {
              case AdSlotKind.detail:
              case AdSlotKind.groupBanner:
                return AdBanner(onFailed: _onAdmobFailed);
              case AdSlotKind.detailMrec:
                return AdBanner(mrec: true, onFailed: _onAdmobFailed);
              case AdSlotKind.musicBanner:
                return AdBanner(unitKey: 'musicBanner', onPaid: MusicAds.paid('banner'), onFailed: _onAdmobFailed);
              case AdSlotKind.musicList:
                return AdmobNativeWidget(small: true, unitKey: 'musicNative', onPaid: MusicAds.paid('native'), onFailed: _onAdmobFailed);
              case AdSlotKind.feed:
                return AdmobNativeWidget(onFailed: _onAdmobFailed);
              case AdSlotKind.comments:
              case AdSlotKind.list:
              case AdSlotKind.chatList:
              case AdSlotKind.groupFeed:
                return AdmobNativeWidget(small: true, onFailed: _onAdmobFailed);
            }
          case _Mode.none:
            return const SizedBox.shrink();
        }
      },
    );
  }
}
