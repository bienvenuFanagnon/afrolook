import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/greeting_dialog.dart';

/// Une fête avec sa fenêtre de vœux : début inclus, fin exclue, heure locale du téléphone.
class GreetingOccasion {
  final String id; // sert de clé « déjà vu » : un id différent chaque année
  final String eyebrowKey;
  final String titleKey; // sans prénom
  final String titleNameKey; // avec {nom}
  final List<String> messageKeys; // textes français (traduits par tr_fetes.dart) : un seul est montré par personne
  final DateTime start;
  final DateTime end;
  final IconData icon;
  const GreetingOccasion({
    required this.id,
    required this.eyebrowKey,
    required this.titleKey,
    required this.titleNameKey,
    required this.messageKeys,
    required this.start,
    required this.end,
    required this.icon,
  });
}

/// Fenêtres de vœux (Noël, fin d'année, Nouvel An). Chacune s'affiche UNE seule fois par compte,
/// et seulement après les 5 secondes obligatoires : si la personne quitte avant, elle la reverra.
class GreetingService {
  GreetingService._();

  static const int mandatorySeconds = 5;

  static final List<GreetingOccasion> occasions = [
    GreetingOccasion(
      id: 'noel2026',
      eyebrowKey: 'Fête de Noël',
      titleKey: 'Joyeux Noël !',
      titleNameKey: 'Joyeux Noël, {nom} !',
      icon: Icons.card_giftcard_rounded,
      start: DateTime(2026, 12, 25),
      end: DateTime(2026, 12, 26),
      messageKeys: [
        'Que cette fête de Noël t\'apporte la joie, la paix et le bonheur partagé avec ceux que tu aimes.',
        'Toute l\'équipe Afrolook te souhaite un Noël rempli de lumière, de rires et de belles rencontres.',
        'Noël est le temps du partage : offre un sourire, un mot gentil, et le bonheur reviendra vers toi.',
        'Que ta table soit pleine, ton cœur léger et ta maison remplie d\'amour en ce jour de fête.',
        'Merci d\'être dans la famille Afrolook. Passe un très joyeux Noël !',
      ],
    ),
    GreetingOccasion(
      id: 'merci2026',
      eyebrowKey: 'Fin d\'année',
      titleKey: 'Merci pour cette année !',
      titleNameKey: 'Merci pour cette année, {nom} !',
      icon: Icons.favorite_rounded,
      start: DateTime(2026, 12, 31),
      end: DateTime(2027, 1, 1),
      messageKeys: [
        'Cette année, tu as partagé, créé et fait vivre Afrolook. Merci du fond du cœur.',
        'Les belles choses se construisent ensemble. Merci d\'avoir été de l\'aventure en 2026.',
        'Chaque jour est une page neuve : que la prochaine année s\'écrive avec courage et espérance.',
        'Ce qui compte, ce ne sont pas les épreuves traversées, mais la force que tu as trouvée pour avancer.',
        'Que 2027 t\'apporte la santé, la paix et la réussite dans tout ce que tu entreprends.',
        'Merci pour ta confiance. Ta présence est la plus belle récompense pour notre équipe.',
        'Garde de cette année les rires, les leçons et les amitiés. Laisse le reste derrière toi.',
        'Un grand merci pour chaque vidéo, chaque message et chaque sourire partagés avec la communauté.',
        'Termine l\'année en paix avec toi-même : tu as fait de ton mieux, et c\'est déjà beaucoup.',
        'À ceux que tu aimes, dis-le ce soir. Les mots tendres sont les plus beaux cadeaux de fin d\'année.',
      ],
    ),
    GreetingOccasion(
      id: 'an2027',
      eyebrowKey: 'Nouvel An',
      titleKey: 'Bonne année 2027 !',
      titleNameKey: 'Bonne année 2027, {nom} !',
      icon: Icons.celebration_rounded,
      start: DateTime(2027, 1, 1),
      end: DateTime(2027, 1, 2),
      messageKeys: [
        'Que cette nouvelle année soit remplie de santé, de joie et de projets qui se réalisent.',
        'Nouvelle année, nouvelles forces : ose commencer ce que tu repoussais depuis longtemps.',
        'Que chaque jour de 2027 te rapproche de tes rêves, un pas après l\'autre.',
        'Toute l\'équipe Afrolook te présente ses meilleurs vœux de bonheur, de paix et de réussite.',
        'Que 2027 t\'apporte des rencontres sincères, des victoires et beaucoup de lumière.',
        'Bonne et heureuse année ! Ensemble, faisons de 2027 une année inoubliable.',
      ],
    ),
  ];

  /// Vrai pendant qu'une fenêtre de vœux est ouverte (l'accueil attend avant d'ouvrir d'autres fenêtres).
  static bool isShowing = false;

  /// La fête dont la fenêtre est ouverte à la date [now], sinon null.
  static GreetingOccasion? current(DateTime now, {List<GreetingOccasion>? list}) {
    for (final o in list ?? occasions) {
      if (!now.isBefore(o.start) && now.isBefore(o.end)) return o;
    }
    return null;
  }

  /// Choix STABLE d'un message pour une personne (même compte = même texte, comptes différents = textes différents).
  static int pick(String seed, int count) {
    if (count <= 1) return 0;
    var h = 0x811C9DC5; // FNV-1a 32 bits
    for (final u in seed.codeUnits) {
      h = ((h ^ u) * 0x01000193) & 0xFFFFFFFF;
    }
    return h % count;
  }

  static String _seenKey(GreetingOccasion o, String? userId) => 'greeting_seen_${o.id}_${userId ?? 'anonyme'}';

  static Future<bool> alreadySeen(GreetingOccasion o, String? userId) async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_seenKey(o, userId)) ?? false;
  }

  static Future<void> markSeen(GreetingOccasion o, String? userId) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_seenKey(o, userId), true);
  }

  /// Ouvre la fenêtre de vœux du jour si elle est due. Se termine quand elle est fermée (ou tout de suite s'il n'y en a pas).
  static Future<void> showIfDue(
    BuildContext context, {
    required String? userId,
    String? firstName,
    DateTime? now,
    int seconds = mandatorySeconds,
  }) async {
    if (isShowing) return;
    final o = current(now ?? DateTime.now());
    if (o == null) return;
    if (await alreadySeen(o, userId)) return;
    if (!context.mounted) return;
    final name = (firstName ?? '').trim().split(RegExp(r'\s+')).first;
    final message = o.messageKeys[pick('${userId ?? 'anonyme'}_${o.id}', o.messageKeys.length)];
    isShowing = true;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withOpacity(0.75),
        builder: (_) => GreetingDialog(
          icon: o.icon,
          eyebrowKey: o.eyebrowKey,
          titleKey: name.isEmpty ? o.titleKey : o.titleNameKey,
          name: name,
          messageKey: message,
          seconds: seconds,
          // « vu » seulement quand les 5 secondes sont écoulées
          onElapsed: () => markSeen(o, userId),
        ),
      );
    } finally {
      isShowing = false;
    }
  }
}
