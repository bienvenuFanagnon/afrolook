import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

/// Mesure des campagnes Meta (04/12/2026) : SDK Meta « App Events ».
///
/// Envoyés automatiquement par le SDK (rien à faire ici) : installation, ouverture de l'application,
/// achats de pièces Google Play et App Store (option « Référence automatiquement les achats intégrés »
/// activée chez Meta : ne JAMAIS les renvoyer ici, ils seraient comptés deux fois).
///
/// Envoyés par l'application : inscription terminée, abonnement (Gold) payé en pièces.
/// Un échec ne bloque jamais l'application (pas de connexion, SDK absent dans les tests, web…).
class MetaEvents {
  MetaEvents._();

  static FacebookAppEvents? _fb;

  /// Remplaçable dans les tests.
  @visibleForTesting
  static Future<void> Function(String name, Map<String, Object> params, double? value)? sendOverride;

  static bool get _supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  static Future<void> _send(String name, Map<String, Object> params, {double? value}) async {
    try {
      final o = sendOverride;
      if (o != null) return await o(name, params, value);
      if (!_supported) return;
      final fb = _fb ??= FacebookAppEvents();
      if (name == 'fb_mobile_complete_registration') {
        await fb.logCompletedRegistration(registrationMethod: params['fb_registration_method'] as String?);
      } else {
        await fb.logEvent(name: name, parameters: params, valueToSum: value);
      }
    } catch (e) {
      debugPrint('Meta : événement $name non envoyé ($e)');
    }
  }

  /// Profil créé avec succès (POST /me/register).
  static Future<void> registration({String method = 'email'}) =>
      _send('fb_mobile_complete_registration', {'fb_registration_method': method});

  /// Abonnement payé en pièces et activé par le serveur. [priceFcfa] : prix affiché en FCFA.
  static Future<void> subscription({required String plan, required int months, required num priceFcfa}) =>
      _send('Subscribe', {'fb_currency': 'XOF', 'plan': plan, 'months': months}, value: priceFcfa.toDouble());
}
