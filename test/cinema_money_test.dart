import 'package:flutter_test/flutter_test.dart';
import 'package:afrotok/pages/cinema/cinema_money.dart';

void main() {
  test('gains du Cinéma : le registre en F s\'affiche en pièces, 2,5 pièces pour 1 F', () {
    expect(cinemaCoins(28), 70);
    expect(cinemaCoins(5000), 12500);
    expect(cinemaCoins(null), 0);
    expect(cinemaCoins('40'), 100);
    expect(cinemaXof(70), 28);
    expect(cinemaXof(12500), 5000);
    expect(cinemaCoinsText(28), '70 pièces');
    expect(cinemaCoinsText(5000).replaceAll(RegExp(r'\s'), ' '), '12 500 pièces');
  });
}
