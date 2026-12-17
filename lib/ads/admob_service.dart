import 'dart:async';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:afrotok/services/api/regie_api.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/model_data.dart';
import 'ad_backoff.dart';
import 'ad_config.dart';
import 'ad_revenue_tracker.dart';
import 'rewarded_ads.dart' show RewardedOutcome;
import 'ad_gate.dart';
import 'appodeal_service.dart';

/// AdMob : consentement, initialisation, pub plein écran et pub récompensée.
/// Les bannières et pubs natives sont dans admob_widgets.dart.
class AdmobService {
  AdmobService._();

  /// Vrai quand le SDK est initialisé ET que le consentement permet de demander des pubs.
  static final ValueNotifier<bool> ready = ValueNotifier(false);
  static bool _started = false;

  /// Dernières erreurs de chargement renvoyées par Google (affichées dans l'écran admin).
  static final Map<String, String> lastErrors = {};
  static void _err(String type, LoadAdError e) {
    lastErrors[type] = 'code ${e.code} : ${e.message}';
    debugPrint('[Ads] $type : ${lastErrors[type]}');
  }

  static Future<void> init() async {
    if (_started || !AdConfig.isMobile) return;
    _started = true;
    try {
      await AdConfig.load(force: true);
      await AdGate.init();
      if (!AdConfig.loaded && !kDebugMode) {
        // Configuration illisible (réseau, connexion pas encore faite) : on réessaiera plus tard (ensureInit)
        _started = false;
        return;
      }
      if (!AdConfig.current.enabled) {
        // Pubs coupées : on n'initialise rien (aucun suivi, aucune demande de consentement).
        _started = false;
        return;
      }
      await _requestConsent();
      await MobileAds.instance.updateRequestConfiguration(RequestConfiguration(
        maxAdContentRating: MaxAdContentRating.t,
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.unspecified,
      ));
      await MobileAds.instance.initialize();
      ready.value = await ConsentInformation.instance.canRequestAds();
      // Bannières : Appodeal démarre une fois le consentement obtenu (même consentement Google, pas de seconde question)
      if (ready.value) unawaited(AppodealService.init());
    } catch (e) {
      debugPrint('[Ads] init : $e');
      _started = false;
    }
  }

  /// Message de consentement Google (Europe) puis autorisation de suivi iPhone.
  static Future<void> _requestConsent() async {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
        } catch (_) {}
        if (!done.isCompleted) done.complete();
      },
      (_) {
        if (!done.isCompleted) done.complete();
      },
    );
    await done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS &&
          await AppTrackingTransparency.trackingAuthorizationStatus == TrackingStatus.notDetermined) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (_) {}
  }

  static DateTime? _lastTry;

  /// Relance l'initialisation si elle n'a pas abouti (configuration pas encore lisible au démarrage).
  /// Appelée par les emplacements publicitaires ; au plus une tentative toutes les 30 secondes.
  static void ensureInit() {
    if (ready.value || _started || !AdConfig.isMobile) return;
    final t = _lastTry;
    if (t != null && DateTime.now().difference(t) < const Duration(seconds: 30)) return;
    _lastTry = DateTime.now();
    unawaited(init());
  }

  static AdRequest request() => const AdRequest();

  // ── Pub plein écran (entre les vidéos) ────────────────────────────────────
  static InterstitialAd? _interstitial;
  static bool _loadingInterstitial = false;
  static int _videosClosed = 0;
  static DateTime? _lastInterstitial;

  /// [force] : une personne attend cette pub maintenant (pas d'attente après un échec) ; sans [force], on respecte l'attente de [AdBackoff].
  static void _loadInterstitial({bool force = false}) {
    if (_interstitial != null || _loadingInterstitial) return;
    if (!force && AdBackoff.blocked('interstitial')) return;
    final unit = AdConfig.current.unit('interstitial');
    if (unit.isEmpty) return;
    _loadingInterstitial = true;
    AdFunnel.count('interstitial', 'request');
    InterstitialAd.load(
      adUnitId: unit,
      request: request(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          ad.onPaidEvent = (a, micros, precision, currency) => AdRevenueTracker.record('admob_interstitial', micros, currency);
          _interstitial = ad;
          _loadingInterstitial = false;
          AdBackoff.succeeded('interstitial');
          AdFunnel.count('interstitial', 'loaded');
        },
        onAdFailedToLoad: (e) {
          _loadingInterstitial = false;
          AdBackoff.failed('interstitial');
          AdFunnel.count('interstitial', 'failed');
          _err('plein écran', e);
        },
      ),
    );
  }

  static Timer? _reload;

  /// Après une pub montrée, la suivante n'est demandée qu'une fois le délai minimal presque passé : avant, elle ne pourrait pas passer.
  /// (Une demande explicite entre-temps reste servie : [showInterstitialNow] charge ou passe par Appodeal.)
  static void _reloadLater() {
    _reload?.cancel();
    final wait = AdConfig.current.interstitialMinGapMinutes - 1;
    if (wait <= 0) {
      _loadInterstitial();
      return;
    }
    _reload = Timer(Duration(minutes: wait), _loadInterstitial);
  }

  /// À appeler quand l'utilisateur ferme la page d'une vidéo : pub plein écran toutes les N vidéos,
  /// jamais pendant les premières minutes de la session, 1 toutes les X minutes et un maximum par jour.
  static Future<void> onVideoClosed(UserData? user) async {
    final c = AdConfig.current;
    if (!c.interstitialEnabled || !AdGate.canShowType(user, 'interstitial')) return;
    _videosClosed++;
    if (_videosClosed % c.interstitialEveryVideos != 0) return;
    if (DateTime.now().difference(AdGate.sessionStart).inMinutes < c.interstitialWarmupMinutes) return;
    final last = _lastInterstitial;
    if (last != null && DateTime.now().difference(last).inMinutes < c.interstitialMinGapMinutes) return;
    if (!await _underDailyCap('ad_inter', c.interstitialMaxPerDay)) return;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _reloadLater();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _reloadLater();
      },
    );
    _lastInterstitial = DateTime.now();
    await _countToday('ad_inter');
    AdFunnel.count('interstitial', 'shown');
    await ad.show();
  }

  /// Pub plein écran entre deux écoutes de la page Musique : attend sa fermeture avant de rendre la main.
  /// Mêmes garde-fous que dans le fil (pas pendant les premières minutes, écart minimum, plafond par jour).
  static Future<bool> showInterstitialAndWait(UserData? user, {required int maxPerDay, String capKey = 'ad_inter_music', bool warmup = true}) async {
    final c = AdConfig.current;
    if (!c.interstitialEnabled || !AdGate.canShowType(user, 'interstitial')) return false;
    if (warmup && DateTime.now().difference(AdGate.sessionStart).inMinutes < c.interstitialWarmupMinutes) return false;
    final last = _lastInterstitial;
    if (last != null && DateTime.now().difference(last).inMinutes < c.interstitialMinGapMinutes) return false;
    if (!await _underDailyCap(capKey, maxPerDay)) return false;
    final ad = _interstitial;
    if (ad == null) {
      _loadInterstitial();
      return false;
    }
    _interstitial = null;
    final done = Completer<bool>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _reloadLater();
        if (!done.isCompleted) done.complete(true);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _reloadLater();
        if (!done.isCompleted) done.complete(false);
      },
    );
    _lastInterstitial = DateTime.now();
    await _countToday(capKey);
    AdFunnel.count('interstitial', 'shown');
    await ad.show();
    return done.future;
  }

  /// Affiche tout de suite une pub plein écran (appel explicite d'une page), sans les plafonds du fil.
  static Future<bool> showInterstitialNow({VoidCallback? onDismissed, VoidCallback? onFailed}) async {
    final ad = _interstitial;
    if (ad == null || !ready.value) {
      _loadInterstitial(force: true);
      // AdMob n'a rien de prêt : Appodeal prend le relais (autre jeu de réseaux, plus de chances de remplissage)
      if (await AppodealService.showInterstitial(onDismissed: onDismissed)) return true;
      onFailed?.call();
      return false;
    }
    _interstitial = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        _reloadLater();
        onDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        _reloadLater();
        onFailed?.call();
      },
    );
    AdFunnel.count('interstitial', 'shown');
    await ad.show();
    return true;
  }

  static void preloadInterstitial() => _loadInterstitial();

  /// Précharge la pub plein écran. [fromVideo] : appel d'une page vidéo ; on ne la demande alors que si elle peut vraiment passer à la fermeture de la
  /// prochaine vidéo (bonne vidéo du rang, début de session passé, écart minimal, plafond du jour non atteint : voir [AdPlan]) ; sinon ce serait une demande perdue.
  ///
  /// Ailleurs, même principe : délai depuis la dernière pub, plafond du jour ([capKey] / [maxPerDay]) et début de session ([sessionRule]).
  /// [checked] : l'appelant a ses propres règles et les a vérifiées, ou la personne choisira elle-même de voir la pub.
  static Future<void> warmUpInterstitial(UserData? user,
      {bool fromVideo = false, bool checked = false, String? capKey, int maxPerDay = 0, bool sessionRule = false}) async {
    final c = AdConfig.current;
    if (!c.interstitialEnabled || !AdGate.canShowType(user, 'interstitial')) return;
    if (fromVideo) {
      final last = _lastInterstitial;
      final ok = AdPlan.interstitialWorthLoading(
        videosClosed: _videosClosed,
        every: c.interstitialEveryVideos,
        sinceSessionStart: DateTime.now().difference(AdGate.sessionStart),
        warmupMinutes: c.interstitialWarmupMinutes,
        sinceLastInterstitial: last == null ? null : DateTime.now().difference(last),
        minGapMinutes: c.interstitialMinGapMinutes,
        underDailyCap: await _underDailyCap('ad_inter', c.interstitialMaxPerDay),
      );
      if (!ok) return;
    } else if (!checked) {
      final last = _lastInterstitial;
      final ok = AdPlan.interstitialPreloadUseful(
        sinceLastInterstitial: last == null ? null : DateTime.now().difference(last),
        minGapMinutes: c.interstitialMinGapMinutes,
        underDailyCap: capKey == null || await _underDailyCap(capKey, maxPerDay),
        sinceSessionStart: sessionRule ? DateTime.now().difference(AdGate.sessionStart) : null,
        warmupMinutes: c.interstitialWarmupMinutes,
      );
      if (!ok) return;
    }
    _loadInterstitial();
  }

  // ── Pub récompensée : 1 jour sans pub ────────────────────────────────────
  static RewardedAd? _rewarded;
  static bool _loadingRewarded = false;
  static final ValueNotifier<bool> rewardedReadyNotifier = ValueNotifier(false);

  /// [force] : une personne veut la voir maintenant (pas d'attente après un échec).
  static void loadRewarded({bool force = false}) {
    if (_rewarded != null || _loadingRewarded) return;
    if (!force && AdBackoff.blocked('rewarded')) return;
    final unit = AdConfig.current.unit('rewarded');
    if (unit.isEmpty) return;
    _loadingRewarded = true;
    AdFunnel.count('rewarded', 'request');
    RewardedAd.load(
      adUnitId: unit,
      request: request(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          ad.onPaidEvent = (a, micros, precision, currency) => AdRevenueTracker.record('admob_rewarded', micros, currency);
          _rewarded = ad;
          _loadingRewarded = false;
          rewardedReadyNotifier.value = true;
          AdBackoff.succeeded('rewarded');
          AdFunnel.count('rewarded', 'loaded');
        },
        onAdFailedToLoad: (e) {
          _loadingRewarded = false;
          AdBackoff.failed('rewarded');
          AdFunnel.count('rewarded', 'failed');
          _err('récompensée', e);
        },
      ),
    );
  }

  static bool get rewardedReady => _rewarded != null;

  /// Affiche la pub récompensée. [onEarned] est appelé quand l'utilisateur l'a regardée en entier.
  static bool showRewarded({required VoidCallback onEarned, VoidCallback? onDismissed}) {
    final ad = _rewarded;
    if (ad == null) {
      loadRewarded(force: true);
      return false;
    }
    _rewarded = null;
    rewardedReadyNotifier.value = false;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        loadRewarded();
        if (earned) onEarned();
        onDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        loadRewarded();
        onDismissed?.call();
      },
    );
    AdFunnel.count('rewarded', 'shown');
    ad.show(onUserEarnedReward: (_, __) => earned = true);
    return true;
  }

  /// Charge (si besoin) puis affiche une pub récompensée ; retourne `true` si elle a été regardée en entier.
  /// [userId] est transmis à AdMob pour la vérification côté serveur.
  static Future<bool> watchRewarded({String? userId}) async => (await watchRewardedOutcome(userId: userId)) == RewardedOutcome.earned;

  /// Comme [watchRewarded], mais distingue le cas « aucune pub disponible » (on peut alors essayer un autre réseau) de « pub fermée avant la fin ».
  static Future<RewardedOutcome> watchRewardedOutcome({String? userId}) async {
    loadRewarded(force: true);
    for (var i = 0; i < 20 && _rewarded == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    final ad = _rewarded;
    if (ad == null) return RewardedOutcome.noAd;
    _rewarded = null;
    rewardedReadyNotifier.value = false;
    if (userId != null) {
      await ad.setServerSideOptions(ServerSideVerificationOptions(userId: userId));
    }
    final done = Completer<RewardedOutcome>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        loadRewarded();
        if (!done.isCompleted) done.complete(earned ? RewardedOutcome.earned : RewardedOutcome.dismissed);
      },
      onAdFailedToShowFullScreenContent: (a, _) {
        a.dispose();
        loadRewarded();
        if (!done.isCompleted) done.complete(RewardedOutcome.noAd);
      },
    );
    AdFunnel.count('rewarded', 'shown');
    await ad.show(onUserEarnedReward: (_, __) => earned = true);
    return done.future;
  }

  /// Demande au serveur d'accorder 1 jour sans pub (plafonné par jour). Retourne la fin (ms) ou null.
  static Future<int?> claimAdFreeDay() async {
    try {
      final r = await RegieApi.rewardsClaim('adfree_24h');
      final until = r['until'];
      return until is num ? until.toInt() : (until is String ? DateTime.tryParse(until)?.millisecondsSinceEpoch : null);
    } catch (_) {
      return null;
    }
  }

  // ── Compteurs journaliers ─────────────────────────────────────────────────
  static String _day() {
    final n = DateTime.now();
    return '${n.year}${n.month}${n.day}';
  }

  static Future<bool> _underDailyCap(String key, int max) async {
    try {
      final sp = await SharedPreferences.getInstance();
      if (sp.getString('${key}_day') != _day()) return max > 0;
      return (sp.getInt('${key}_n') ?? 0) < max;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _countToday(String key) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final same = sp.getString('${key}_day') == _day();
      await sp.setString('${key}_day', _day());
      await sp.setInt('${key}_n', same ? (sp.getInt('${key}_n') ?? 0) + 1 : 1);
    } catch (_) {}
  }

  /// Outil de diagnostic pour l'admin (liste des demandes et réponses AdMob).
  static void openInspector() {
    if (AdConfig.isMobile) MobileAds.instance.openAdInspector((_) {});
  }
}
