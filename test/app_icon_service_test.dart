import 'package:afrotok/services/app_icon_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final seasons = [
    AppIconSeason('noel', DateTime(2026, 12, 17), DateTime(2027, 1, 1)),
    AppIconSeason('an', DateTime(2027, 1, 1), DateTime(2027, 1, 5)),
  ];

  test('icône normale avant et après les périodes', () {
    expect(AppIconService.wanted(DateTime(2026, 12, 16, 23, 59), list: seasons), 'default');
    expect(AppIconService.wanted(DateTime(2027, 1, 5), list: seasons), 'default');
    expect(AppIconService.wanted(DateTime(2027, 3, 1), list: seasons), 'default');
  });

  test('icône de Noël du 17 au 31 décembre inclus', () {
    expect(AppIconService.wanted(DateTime(2026, 12, 17), list: seasons), 'noel');
    expect(AppIconService.wanted(DateTime(2026, 12, 25, 12), list: seasons), 'noel');
    expect(AppIconService.wanted(DateTime(2026, 12, 31, 23, 59), list: seasons), 'noel');
  });

  test('icône de Nouvel An du 1er au 4 janvier, normale dès le 5', () {
    expect(AppIconService.wanted(DateTime(2027, 1, 1), list: seasons), 'an');
    expect(AppIconService.wanted(DateTime(2027, 1, 4, 23, 59), list: seasons), 'an');
    expect(AppIconService.wanted(DateTime(2027, 1, 5), list: seasons), 'default');
  });

  test('les saisons réelles du code suivent le même calendrier', () {
    expect(AppIconService.wanted(DateTime(2026, 12, 25)), 'noel');
    expect(AppIconService.wanted(DateTime(2027, 1, 2)), 'an');
    expect(AppIconService.wanted(DateTime(2027, 1, 6)), 'default');
  });
}
