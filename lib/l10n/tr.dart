import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'tr_canaux.dart';
import 'tr_defi.dart';
import 'tr_etude.dart';
import 'tr_menu.dart';
import 'tr_promo.dart';
import 'tr_quiz.dart';
import 'tr_quiz_challenge.dart';
import 'tr_money.dart';
import 'tr_rewards.dart';
import 'tr_social.dart';
import 'tr_templates.dart';
import 'tr_card.dart';
import 'tr_tuto.dart';
import 'tr_offerwall.dart';
import 'tr_share.dart';
import 'tr_creator.dart';
import 'tr_b2.dart';
import 'tr_restes.dart';
import 'tr_audit.dart';
import 'tr_refonte.dart';
import 'tr_live.dart';
import 'tr_videos.dart';
import 'tr_extra.dart';
import 'tr_extra2.dart';
import 'tr_extra3.dart';
import 'tr_extra4.dart';
import 'tr_extra5.dart';
import 'tr_partner_tasks.dart';
import 'tr_creation.dart';
import 'tr_replies.dart';
import 'tr_texte.dart';
import 'tr_amis.dart';
import 'tr_beaute.dart';
import 'tr_montage.dart';
import 'tr_quiz2.dart';
import 'tr_cinema.dart';
import 'tr_moderation.dart';
import 'tr_fetes.dart';

/// Traduction à partir du texte français (utilisée pour les écrans qui
/// avaient leurs textes écrits en dur).
///
///   Text(context.tr('Recharger'))
///   Text(context.tr('{n} pièces', {'n': TxAmount.fmt(coins)}))
///
/// Les dictionnaires sont rangés par zone (tr_menu.dart, tr_money.dart…),
/// avec pour chaque texte français ses traductions en, es, de, ar, pt, zh, sw.
/// Repli : langue demandée → anglais → texte français.
const List<Map<String, Map<String, String>>> _dictionaries = [kTrFetes, kTrModeration, kTrCinema, kTrOfferwall, kTrShare, kTrCreator, kTrPromo, kTrMenu, kTrMoney, kTrCanaux, kTrTuto, kTrSocial, kTrRewards, kTrQuiz, kTrQuizChallenge, kTrEtude, kTrDefi, kTrTemplates, kTrCard, kTrB2, kTrRestes, kTrAudit, kTrPartnerTasks, kTrRefonte, kTrLive, kTrExtra, kTrExtra2, kTrExtra3, kTrExtra4, kTrExtra5, kTrCreation, kTrReplies, kTrTexte, kTrAmis, kTrBeaute, kTrVideos, kTrMontage, kTrQuiz2];

final Map<String, Map<String, String>> _all = {
  for (final d in _dictionaries) ...d,
};

String trFor(String lang, String fr, [Map<String, Object?> args = const {}]) {
  var out = fr;
  if (lang != 'fr') {
    final entry = _all[fr];
    if (entry == null) {
      if (kDebugMode) debugPrint('🌐 tr manquant : "$fr"');
    } else {
      out = entry[lang] ?? entry['en'] ?? fr;
    }
  }
  args.forEach((k, v) => out = out.replaceAll('{$k}', '$v'));
  return out;
}

/// Langue courante de l'app, tenue à jour par LocaleProvider.
String trCurrentLanguage = 'fr';

/// Variante sans BuildContext (fonctions utilitaires, champs initialisés).
String tr(String fr, [Map<String, Object?> args = const {}]) => trFor(trCurrentLanguage, fr, args);

extension TrContext on BuildContext {
  String tr(String fr, [Map<String, Object?> args = const {}]) =>
      trFor(Localizations.localeOf(this).languageCode, fr, args);
}
