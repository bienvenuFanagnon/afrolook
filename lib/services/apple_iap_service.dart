import 'payment_report.dart';
import 'dart:async';

import 'package:afrolook_api_client/afrolook_api_client.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/coin_pack.dart';
import 'api/ads_wallet_api.dart';
import 'api/api_identity.dart';
import 'api/wallet_api.dart';
import '../utils/platform_guard.dart';

enum AppleIapEventType { success, canceled, error, pending }

class AppleIapEvent {
  final AppleIapEventType type;
  final int coins;
  final String message;

  /// Recharge du SOLDE ANNONCEUR (et non des pièces) : [adsCreditedXof] est le montant ajouté, [adsBalanceXof] le nouveau solde.
  final bool adsTopup;
  final int adsCreditedXof;
  final int adsBalanceXof;
  const AppleIapEvent(this.type, {this.coins = 0, this.message = '', this.adsTopup = false, this.adsCreditedXof = 0, this.adsBalanceXof = 0});
}

/// Achats de pièces via l'App Store (iOS uniquement).
///
/// Chaque achat est vérifié par la Cloud Function verifyApplePurchase avant d'être
/// terminé auprès d'Apple. Tant qu'il n'est pas terminé, Apple le redonne à chaque
/// lancement : un achat interrompu (coupure réseau, app fermée) finit toujours crédité.
class AppleIapService extends ChangeNotifier {
  AppleIapService._();
  static final AppleIapService instance = AppleIapService._();

  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;
  final StreamController<AppleIapEvent> _events = StreamController<AppleIapEvent>.broadcast();

  bool storeAvailable = true;
  bool loadingProducts = false;
  List<ProductDetails> products = [];
  String? purchasingProductId;
  VoidCallback? onCoinsCredited;

  /// Produits de recharge du SOLDE ANNONCEUR (App Store Connect, consommables), mêmes identifiants que sur Google Play. Le montant crédité est décidé
  /// par le serveur ; ces identifiants servent à reconnaître un achat de recharge parmi les achats de pièces (même flux d'achats App Store).
  /// Recharge du SOLDE ANNONCEUR avec les MÊMES produits que les pièces (décision du propriétaire, 28/12/2026 : aucun nouveau produit). Le montant crédité est
  /// décidé par le serveur ; ici il ne sert qu'à l'affichage et au tri. Un achat sert au solde annonceur OU aux pièces : c'est l'écran « Solde annonceur » qui le décide.
  static Set<String> get adsCreditProductIds => CoinPack.appleProducts.map((p) => p.appleProductId).toSet();

  /// Solde annonceur crédité par produit (FCFA) = valeur du pack (600, 2 400, 6 000).
  static int adsCreditXof(String productId) {
    for (final p in CoinPack.appleProducts) {
      if (p.appleProductId == productId) return p.priceFcfa.toInt();
    }
    return 0;
  }

  /// Produit dont l'achat en cours (ou repris au lancement) recharge le solde annonceur ; mémorisé pour survivre à une fermeture de l'application.
  String? _adsIntentProductId;
  static const String _intentKey = 'ads_topup_intent_apple';

  Future<void> _saveIntent(String? productId) async {
    _adsIntentProductId = productId;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (productId == null) {
        await prefs.remove(_intentKey);
      } else {
        await prefs.setString(_intentKey, productId);
      }
    } catch (_) {}
  }

  /// Cet achat est-il une recharge du solde annonceur ? (achat lancé depuis l'écran « Solde annonceur », même après un redémarrage)
  Future<bool> _isAdsPurchase(PurchaseDetails purchase) async {
    if (_adsIntentProductId == null) {
      try {
        _adsIntentProductId = (await SharedPreferences.getInstance()).getString(_intentKey);
      } catch (_) {}
    }
    return _adsIntentProductId != null && _adsIntentProductId == purchase.productID;
  }

  bool loadingAdsProducts = false;
  List<ProductDetails> adsProducts = [];

  Stream<AppleIapEvent> get events => _events.stream;

  /// Même valeur que appAccountTokenFor() côté serveur : lie l'achat au compte Afrolook.
  static String appAccountToken(String uid) => const Uuid().v5(Namespace.url.value, 'afrolook:$uid');

  int coinsFor(String productId) =>
      CoinPack.appleProducts.firstWhere((p) => p.appleProductId == productId, orElse: () => CoinPack(coins: 0, priceFcfa: 0)).coins;

  /// À appeler une fois l'utilisateur connecté ; sans effet hors iOS.
  void start() {
    if (!kIsAppleStore || _sub != null) return;
    _sub = _iap.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => debugPrint('AppleIapService: $e'),
    );
  }

  Future<void> loadProducts() async {
    if (!kIsAppleStore) return;
    loadingProducts = true;
    notifyListeners();
    try {
      storeAvailable = await _iap.isAvailable();
      if (storeAvailable) {
        final ids = CoinPack.appleProducts.map((p) => p.appleProductId).toSet();
        final response = await _iap.queryProductDetails(ids);
        products = response.productDetails..sort((a, b) => coinsFor(a.id).compareTo(coinsFor(b.id)));
        if (response.notFoundIDs.isNotEmpty) {
          debugPrint('AppleIapService: produits absents d\'App Store Connect : ${response.notFoundIDs}');
        }
      }
    } catch (e) {
      debugPrint('AppleIapService.loadProducts: $e');
      storeAvailable = false;
    } finally {
      loadingProducts = false;
      notifyListeners();
    }
  }

  /// Produits de recharge du solde annonceur, avec le prix réel du pays (App Store Connect).
  Future<void> loadAdsProducts() async {
    if (!kIsAppleStore) return;
    loadingAdsProducts = true;
    notifyListeners();
    try {
      storeAvailable = await _iap.isAvailable();
      if (storeAvailable) {
        final response = await _iap.queryProductDetails(adsCreditProductIds);
        adsProducts = response.productDetails..sort((a, b) => adsCreditXof(a.id).compareTo(adsCreditXof(b.id)));
        if (response.notFoundIDs.isNotEmpty) {
          debugPrint('AppleIapService: recharges annonceur absentes d\'App Store Connect : ${response.notFoundIDs}');
        }
      }
    } catch (e) {
      debugPrint('AppleIapService.loadAdsProducts: $e');
      storeAvailable = false;
    } finally {
      loadingAdsProducts = false;
      notifyListeners();
    }
  }

  Future<void> buy(ProductDetails product) => _start(product, ads: false);

  /// Achat du MÊME produit, mais pour recharger le solde annonceur (écran « Solde annonceur »).
  Future<void> buyForAds(ProductDetails product) => _start(product, ads: true);

  Future<void> _start(ProductDetails product, {required bool ads}) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || purchasingProductId != null) return;
    start();
    await _saveIntent(ads ? product.id : null);
    purchasingProductId = product.id;
    notifyListeners();
    try {
      await _iap.buyConsumable(
        purchaseParam: PurchaseParam(productDetails: product, applicationUserName: appAccountToken(uid)),
      );
    } on PlatformException catch (e) {
      debugPrint('AppleIapService.buy: $e');
      PaymentReport.send(provider: 'apple', step: 'buy', code: e.code, message: e.message ?? e);
      _finishUi(const AppleIapEvent(AppleIapEventType.error,
          message: "L'achat n'a pas pu démarrer. Réessaie dans un instant."));
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _events.add(const AppleIapEvent(AppleIapEventType.pending,
              message: "Achat en attente de validation par Apple."));
          break;
        case PurchaseStatus.canceled:
          PaymentReport.send(provider: 'apple', step: 'purchase', code: 'canceled', message: 'Achat annulé par la personne', expected: true);
          await _complete(purchase);
          _finishUi(const AppleIapEvent(AppleIapEventType.canceled));
          break;
        case PurchaseStatus.error:
          PaymentReport.send(provider: 'apple', step: 'purchase', code: purchase.error?.code, message: purchase.error?.message ?? 'Achat en erreur');
          await _complete(purchase);
          _finishUi(const AppleIapEvent(AppleIapEventType.error,
              message: "L'achat n'a pas abouti. Tu n'as pas été débité."));
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _deliver(purchase);
          break;
      }
    }
  }

  Future<void> _deliver(PurchaseDetails purchase) async {
    // Pas connecté (ni Firebase ni session de l'API) : on ne termine pas l'achat, Apple le redonnera au prochain lancement.
    if ((FirebaseAuth.instance.currentUser == null && ApiIdentity.myId == null) || purchase.purchaseID == null) return;
    // achat redonné par Apple au lancement (pas un achat en cours dans la boutique) : aucun message, sauf quand des pièces sont vraiment ajoutées
    final silent = purchasingProductId == null;
    if (await _isAdsPurchase(purchase)) {
      await _deliverAdsCredit(purchase, silent);
      return;
    }
    try {
      // Le reçu est relu chez Apple par l'API avant de créditer (jamais côté application).
      final result = await WalletApi.instance.verifyApple(purchase.purchaseID!);
      await _complete(purchase);
      final coins = (result['coins'] as num?)?.toInt() ?? coinsFor(purchase.productID);
      if (silent && result['already_credited'] == true) return;   // déjà crédité : on termine seulement la transaction chez Apple
      onCoinsCredited?.call();
      _finishUi(AppleIapEvent(AppleIapEventType.success, coins: coins));
    } on ApiException catch (e) {
      final definitive = e.status >= 400 && e.status < 500 && e.status != 401 && e.status != 429 && e.code != 'pending';
      if (!definitive) PaymentReport.send(provider: 'apple', step: 'verify', code: e.code, message: e.message);
      if (definitive) {
        await _complete(purchase);
        _finishUi(const AppleIapEvent(AppleIapEventType.error,
            message: "Cet achat n'a pas pu être validé. Contacte le support si tu as été débité."));
      } else if (silent) {
        return;   // reprise au lancement : nouvel essai au prochain lancement, sans message
      } else {
        // Erreur temporaire : l'achat reste ouvert et sera crédité au prochain lancement.
        _finishUi(const AppleIapEvent(AppleIapEventType.error,
            message: "Paiement reçu, mais la validation a échoué. Tes pièces seront créditées automatiquement "
                "au prochain lancement de l'app."));
      }
    } catch (e) {
      debugPrint('AppleIapService._deliver: $e');
      PaymentReport.send(provider: 'apple', step: 'verify', code: 'client', message: e);
      if (silent) return;
      _finishUi(const AppleIapEvent(AppleIapEventType.error,
          message: "Paiement reçu, mais la validation a échoué. Tes pièces seront créditées automatiquement "
              "au prochain lancement de l'app."));
    }
  }

  /// Recharge du solde annonceur : l'API relit la transaction chez Apple et crédite le solde annonceur (jamais le portefeuille de pièces).
  Future<void> _deliverAdsCredit(PurchaseDetails purchase, bool silent) async {
    try {
      final result = await AdsWalletApi.instance.verifyApple(purchase.purchaseID!);
      await _complete(purchase);
      await _saveIntent(null);
      if (silent && result['alreadyCredited'] == true) return;
      onAdsCredited?.call();
      _finishUi(AppleIapEvent(AppleIapEventType.success,
          adsTopup: true,
          adsCreditedXof: (result['creditedXof'] as num?)?.toInt() ?? adsCreditXof(purchase.productID),
          adsBalanceXof: (result['balanceXof'] as num?)?.toInt() ?? 0));
    } on ApiException catch (e) {
      final definitive = e.status >= 400 && e.status < 500 && e.status != 401 && e.status != 429 && e.code != 'pending';
      if (!definitive) PaymentReport.send(provider: 'apple', step: 'verify_ads', code: e.code, message: e.message);
      if (definitive) {
        await _complete(purchase);
        _finishUi(const AppleIapEvent(AppleIapEventType.error,
            adsTopup: true, message: "Cet achat n'a pas pu être validé. Contacte le support si tu as été débité."));
      } else if (silent) {
        return;
      } else {
        _finishUi(const AppleIapEvent(AppleIapEventType.error,
            adsTopup: true, message: "Paiement reçu, mais la validation a échoué. Ton solde sera crédité automatiquement au prochain lancement de l'app."));
      }
    } catch (e) {
      debugPrint('AppleIapService._deliverAdsCredit: $e');
      PaymentReport.send(provider: 'apple', step: 'verify_ads', code: 'client', message: e);
      if (silent) return;
      _finishUi(const AppleIapEvent(AppleIapEventType.error,
          adsTopup: true, message: "Paiement reçu, mais la validation a échoué. Ton solde sera crédité automatiquement au prochain lancement de l'app."));
    }
  }

  VoidCallback? onAdsCredited;

  Future<void> _complete(PurchaseDetails purchase) async {
    if (purchase.pendingCompletePurchase) {
      try {
        await _iap.completePurchase(purchase);
      } catch (e) {
        debugPrint('AppleIapService.completePurchase: $e');
      }
    }
  }

  void _finishUi(AppleIapEvent event) {
    purchasingProductId = null;
    _saveIntent(null);
    notifyListeners();
    _events.add(event);
  }
}
