import 'package:afrolook_api_client/afrolook_api_client.dart';
import 'package:afrotok/services/api/api_gateway.dart';

/// Solde ANNONCEUR (FCFA) de la régie Afrolook Ads, vu depuis l'application.
///
/// C'est le même solde que sur le site afrolookmedia.com/ads (même compte, même e-mail). Il n'a AUCUN lien avec le portefeuille de l'application
/// (pièces, gains à retirer, dépôt) : autres tables côté serveur, pas de retrait, pas de virement de l'un à l'autre, pas d'achat de pièces avec ce solde.
/// Le montant crédité vient toujours du serveur (grille de produits) : l'application n'envoie que l'identifiant du produit et le jeton d'achat Google Play (ou l'identifiant de transaction App Store).
class AdsWalletApi {
  AdsWalletApi._();
  static final AdsWalletApi instance = AdsWalletApi._();

  ApiClient get _c => ApiGateway.instance.client;

  static Map<String, dynamic> _map(dynamic r) {
    final d = ApiClient.data(r);
    return d is Map ? Map<String, dynamic>.from(d) : <String, dynamic>{};
  }

  /// `balanceXof`, `products` (productId, creditedXof, estimatedPriceXof) et `transactions` (20 derniers mouvements).
  Future<Map<String, dynamic>> wallet() async => _map(await _c.get('/ads/wallet'));

  /// Le serveur relit l'achat chez Google puis crédite le solde (une seule fois par jeton). Réponse : creditedXof, balanceXof, alreadyCredited.
  Future<Map<String, dynamic>> verifyGoogle(String productId, String purchaseToken) async =>
      _map(await _c.post('/ads/wallet/google', body: {'product_id': productId, 'purchase_token': purchaseToken}));

  /// iPhone : le serveur relit la transaction chez Apple puis crédite le solde (une seule fois par transaction). Même réponse que [verifyGoogle].
  Future<Map<String, dynamic>> verifyApple(String transactionId) async => _map(await _c.post('/ads/wallet/apple', body: {'transaction_id': transactionId}));

  /// Message en français prêt à afficher.
  static String message(Object e, {String fallback = 'Une erreur est survenue. Réessaie.'}) {
    if (e is ApiException) {
      if (e.isNetwork) return 'Connexion impossible. Vérifie ta connexion puis réessaie.';
      return e.message.isNotEmpty ? e.message : fallback;
    }
    return fallback;
  }
}
