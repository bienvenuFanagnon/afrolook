import 'package:afrotok/models/coin_pack.dart';
import 'package:afrotok/services/apple_iap_service.dart';
import 'package:afrotok/services/google_play_iap_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('la recharge du solde annonceur réutilise exactement les produits de pièces, sans aucun nouveau produit', () {
    const coins = {
      'com.afrotok.afrotok.coins1000',
      'com.afrotok.afrotok.coins4000',
      'com.afrotok.afrotok.coins10000',
    };
    expect(GooglePlayIapService.adsCreditProductIds, coins);
    expect(AppleIapService.adsCreditProductIds, coins);
    expect(CoinPack.playProducts.map((p) => p.playProductId).toSet(), coins);
  });

  test('le solde annonceur crédité par produit suit la grille du serveur (600, 2 400, 6 000 FCFA)', () {
    for (final f in [GooglePlayIapService.adsCreditXof, AppleIapService.adsCreditXof]) {
      expect(f('com.afrotok.afrotok.coins1000'), 600);
      expect(f('com.afrotok.afrotok.coins4000'), 2400);
      expect(f('com.afrotok.afrotok.coins10000'), 6000);
      expect(f('com.afrotok.afrotok.adscredit5000'), 0);
    }
  });
}
