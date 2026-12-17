import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Une période pendant laquelle l'icône de l'application change (début inclus, fin exclue, heure locale).
class AppIconSeason {
  final String name; // doit exister côté natif : « noel », « an »
  final DateTime start;
  final DateTime end;
  const AppIconSeason(this.name, this.start, this.end);
}

/// Icône de l'application selon la date (Noël, etc.).
///
/// Les images des icônes sont dans la version publiée sur les stores (Android : activity-alias,
/// iOS : AppIconNoel). Ici on ne fait que CHOISIR laquelle afficher : ce code peut être livré
/// par un patch Shorebird, sans nouvelle version. Ajouter une NOUVELLE icône demande une nouvelle version.
class AppIconService {
  AppIconService._();

  static const MethodChannel _channel = MethodChannel('afrolook/app_icon');
  static const String normal = 'default';

  /// Saisons connues. Hors de ces dates : icône normale.
  static final List<AppIconSeason> seasons = [
    AppIconSeason('noel', DateTime(2026, 12, 17), DateTime(2027, 1, 1)), // Noël : du 17 au 31 décembre
    AppIconSeason('an', DateTime(2027, 1, 1), DateTime(2027, 1, 5)), // Nouvel An : du 1er au 4 janvier, icône normale dès le 5
  ];

  /// Nom de l'icône voulue à la date [now].
  static String wanted(DateTime now, {List<AppIconSeason>? list}) {
    for (final s in list ?? seasons) {
      if (!now.isBefore(s.start) && now.isBefore(s.end)) return s.name;
    }
    return normal;
  }

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  /// À appeler au démarrage : ne change l'icône que si elle diffère de celle voulue
  /// (sur iPhone, chaque changement affiche une fenêtre du système).
  static Future<void> sync() async {
    if (!_supported) return;
    try {
      final target = wanted(DateTime.now());
      final current = await _channel.invokeMethod<String>('current') ?? normal;
      if (current == target) return;
      await _channel.invokeMethod<bool>('set', {'name': target});
    } catch (e) {
      debugPrint('[AppIcon] changement d\'icône impossible : $e');
    }
  }
}
