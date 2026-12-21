import 'package:intl/intl.dart';

/// Gains du Cinéma : le registre du serveur est en F (champs `*_xof`), mais tout s'écrit en pièces pour les personnes
/// (22/12/2026, demande du propriétaire : jamais de « F »). Taux : 2,5 pièces = 1 F.
int cinemaCoins(Object? xof) => (((num.tryParse('${xof ?? 0}') ?? 0) * 5) ~/ 2);

/// Montant en F revenant à un nombre de pièces (arrondi vers le bas : jamais plus que le solde).
int cinemaXof(num coins) => (coins * 2) ~/ 5;

final NumberFormat _fmt = NumberFormat.decimalPattern('fr');

/// Nombre de pièces, avec séparateur de milliers, sans unité (pour `context.tr('{n} pièces', …)`).
String cinemaCoinsNumber(Object? xof) => _fmt.format(cinemaCoins(xof));

/// « 17 pièces » en français (pages d'administration, écrites en français seulement).
String cinemaCoinsText(Object? xof) => '${cinemaCoinsNumber(xof)} pièces';
