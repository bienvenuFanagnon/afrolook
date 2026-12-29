import 'package:afrotok/services/api/users_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('une conversion garde son montant en FCFA et expose les pièces converties à part', () {
    final t = transactionFromApi({
      'id': 'c1', 'kind': 'conversion', 'status': 'completed', 'description_key': 'wallet.conversion',
      'coins': 100, 'amount_xof': 40, 'payment_method': 'coins', 'created_at': '2026-12-01T01:29:22+01:00',
    }, 'u1');
    expect(t.type, 'CONVERSION_PIECES');
    expect(t.montant, 40.0);          // FCFA obtenus
    expect(t.convertedCoins, 100);    // pièces converties (25 pièces = 10 FCFA)
    expect(t.coins, isNull);          // reste un montant FCFA pour les autres écrans
  });

  test('un gain en pièces n\'a pas de « montant total » en FCFA', () {
    final t = transactionFromApi({
      'id': 'r1', 'kind': 'reward', 'status': 'completed', 'description_key': 'wallet.share_earnings',
      'coins': 12, 'amount_xof': 0, 'created_at': '2026-11-30T00:17:06+01:00',
    }, 'u1');
    expect(t.type, 'GAIN_PIECES');
    expect(t.montant, 12.0);
    expect(t.montant_total, 0.0);
    expect(t.coins, 12);
  });

  test('un cadeau reçu et un gain de défi sont reconnus', () {
    expect(transactionFromApi({'id': 'g', 'kind': 'gift', 'status': 'completed', 'description_key': 'wallet.coin_gift_received', 'coins': 5, 'amount_xof': 0, 'created_at': '2026-11-20T10:00:00+01:00'}, 'u1').type, 'CADEAU_PIECES_RECU');
    expect(transactionFromApi({'id': 'd', 'kind': 'defi_payout', 'status': 'completed', 'description_key': '', 'coins': 20, 'amount_xof': 0, 'created_at': '2026-11-20T10:00:00+01:00'}, 'u1').type, 'GAIN_PIECES');
  });
}
