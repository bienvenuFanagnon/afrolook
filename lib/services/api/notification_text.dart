import 'package:afrotok/l10n/tr.dart';
import 'package:flutter/material.dart';

/// Types de notifications ajoutés par le lot B2 de l'API et phrases (traduites) qui les décrivent dans la liste des notifications.
/// Le serveur envoie `title` = pseudo de l'auteur et `body` = extrait ou rien : la phrase est donc écrite ici, dans la langue de l'application.
class NotificationText {
  NotificationText._();

  /// Nouveaux types : mention, j'aime d'un commentaire, republication, soutien par pub, abonné à un canal,
  /// puis (lot « restes ») boost à valider (équipe), nomination comme administrateur d'un canal, intérêt pour un service.
  static const newTypes = {'POST_REVIEW', 'POST_APPROVED', 'POST_REFUSED', 'STAFF_MODERATION', 'VIDEO_REPLY', 'MENTION', 'COMMENT_LIKE', 'REPOST', 'SUPPORT', 'FOLLOW_CANAL', 'BOOST_SOUMIS', 'CANAL_ADMIN', 'SERVICE', 'STAFF_VERIF', 'STAFF_FRAUD', 'STAFF_DISPUTE', 'STAFF_ADS', 'VIRAL', 'STAFF_PAYMENT'};

  /// Notifications d'argent (26/11/2026) : pièces créditées, recharge reçue, paiement non validé, achat remboursé, retrait reçu, payé ou refusé.
  /// Le serveur compose le titre et le texte dans la langue de la personne ; le toucher ouvre le portefeuille.
  static const paymentTypes = {'PAY_COINS', 'PAY_DEPOSIT', 'PAY_FAILED', 'PAY_REFUND', 'WITHDRAW_SENT', 'WITHDRAW_PAID', 'WITHDRAW_REJECTED'};

  /// Groupes de la page (clé = libellé français, traduit à l'affichage), types rangés dans chacun et filtre « par type » correspondant.
  static const Map<String, List<String>> groupTypes = {
    'J\'aime': ['FAVORITE', 'LIKE', 'COMMENT_LIKE'],
    'Commentaires': ['COMMENT', 'COMMENTAIRE', 'REPLY', 'MENTION', 'VIDEO_REPLY'],
    'Abonnés': ['ABONNER', 'FOLLOW_CANAL', 'CANAL_ADMIN', 'INVITATION', 'ACCEPTINVITATION'],
    'Messages': ['MESSAGE', 'GROUP_MESSAGE'],
    'Publications & Lives': ['NEWPOST', 'POST', 'REPOST', 'REPOST_FEED', 'NEWPOST_GROUP', 'RAPPEL_TRENDING', 'LIVE', 'CHALLENGE', 'FRIEND_ACTIVITY', 'VIRAL',
      'DEFI_LAUNCH', 'DEFI_END', 'DEFI_VOTE', 'DEFI_VOTE_CREATOR', 'POST_REVIEW', 'POST_APPROVED', 'POST_REFUSED'],
    'Articles & Contenus': ['ARTICLE', 'CHRONIQUE', 'SERVICE'],
    'Récompenses': ['WEEKLY_REWARD', 'DEFI_WIN'],
    'Commandes': ['ORDER_NEW', 'ORDER_VALIDATED', 'ORDER_FEE', 'ORDER_SHIPPED', 'ORDER_RECEIVED', 'ORDER_CANCELLED', 'ORDER_DISPUTE', 'ORDER_RESOLVED', 'OFFER_NEW', 'OFFER_REPLY'],
    'Gains & Parrainages': ['GAIN', 'PARRAINAGE', 'SUPPORT'],
    'Paiements': ['PAY_COINS', 'PAY_DEPOSIT', 'PAY_FAILED', 'PAY_REFUND', 'WITHDRAW_SENT', 'WITHDRAW_PAID', 'WITHDRAW_REJECTED'],
    'Afrolook': ['MARKETING', 'COMPTE_OFFICIEL', 'USER', 'BOOST_SOUMIS'],
    'À traiter (équipe)': ['STAFF_VERIF', 'STAFF_FRAUD', 'STAFF_DISPUTE', 'STAFF_ADS', 'STAFF_PAYMENT', 'STAFF_MODERATION'],
    // 16/11/2026 : les rappels entrent aussi dans la liste
    'Rappels': ['RAPPEL_ACTIVITE', 'RAPPEL_QUIZ', 'RAPPEL_ETUDE', 'RAPPEL_CONTE', 'RAPPEL_FEED', 'RAPPEL_STREAK', 'RAPPEL_RETOUR', 'RAPPEL_ABOUT', 'RAPPEL_PUB',
      'RAPPEL_CREATEUR', 'RAPPEL_JOURNAL', 'RAPPEL_PARTAGE', 'RAPPEL_TACHES', 'RAPPEL_WIDGET', 'NEWS'],
  };

  /// Notifications dont le serveur compose déjà la phrase complète (« @ana a publié une vidéo », « Le post du moment », rappels) : la liste affiche
  /// ce titre puis le texte, au lieu de « pseudo + phrase » (16/11/2026).
  static bool composedByServer(String? type) {
    final t = (type ?? '').toUpperCase();
    return const {'NEWPOST', 'REPOST_FEED', 'NEWPOST_GROUP', 'LIVE', 'NEWS'}.contains(t) || t.startsWith('RAPPEL_') || t.startsWith('CINEMA_') || paymentTypes.contains(t);
  }

  /// Phrase affichée après le pseudo de l'auteur, ou null pour garder le texte envoyé par le serveur.
  /// [body] : extrait public (mention) ou titre du canal (nouvel abonné).
  static String? sentence(String? type, {String? body}) {
    final b = (body ?? '').trim();
    switch ((type ?? '').toUpperCase()) {
      case 'FRIEND_ACTIVITY':
        // le serveur envoie « action|pseudo de l'auteur de la publication » (action : like, comment ou repost)
        final parts = b.split('|');
        final who = parts.length > 1 && parts[1].isNotEmpty ? '@${parts[1]}' : tr('un ami');
        final verb = switch (parts.first) {
          'comment' => tr('a commenté la publication de {who}', {'who': who}),
          'repost' => tr('a republié la publication de {who}', {'who': who}),
          _ => tr('a aimé la publication de {who}', {'who': who}),
        };
        return verb;
      case 'MENTION':
        return b.isEmpty ? tr('vous a mentionné') : '${tr('vous a mentionné')} : « $b »';
      case 'ORDER_NEW':
        return b.isEmpty ? tr('vous a passé une commande') : '${tr('vous a passé une commande')} : $b';
      case 'ORDER_VALIDATED':
        return tr('a validé la commande');
      case 'ORDER_FEE':
        return tr('a modifié les frais de livraison : acceptez-les ou refusez');
      case 'ORDER_SHIPPED':
        return tr('a expédié votre commande');
      case 'ORDER_RECEIVED':
        return tr("a confirmé la réception : l'argent est versé");
      case 'ORDER_CANCELLED':
        return tr('a annulé la commande');
      case 'ORDER_DISPUTE':
        return tr('a signalé un problème sur la commande');
      case 'ORDER_RESOLVED':
        return tr("L'équipe a tranché le litige de la commande");
      case 'OFFER_NEW':
        return b.isEmpty ? tr('propose un prix sur votre article') : '${tr('propose un prix sur votre article')} : $b';
      case 'OFFER_REPLY':
        return tr('a répondu à votre offre');
      // contrôle IA des publications (04/12/2026) : le serveur envoie le titre « Afrolook » ; refus : le corps contient le motif
      case 'POST_REVIEW':
        return tr("Votre publication est en cours de vérification par l'équipe ; elle n'est pas visible pour le moment.");
      case 'POST_APPROVED':
        return tr('Votre publication est approuvée : elle est de nouveau visible.');
      case 'POST_REFUSED':
        return b.isEmpty ? tr('Votre publication a été refusée.') : '${tr('Votre publication a été refusée')} : $b';
      case 'STAFF_MODERATION':
        return b.isEmpty ? tr('a une publication retenue par le contrôle IA') : '${tr('a une publication retenue par le contrôle IA')} : $b';
      case 'VIDEO_REPLY':
        return tr('vous a répondu en vidéo');
      case 'COMMENT_LIKE':
        return tr('a aimé votre commentaire');
      case 'REPOST':
        return tr('a republié votre publication');
      case 'VIRAL':
        return tr('Ton post décolle 🔥 Beaucoup de monde réagit en ce moment');
      case 'SUPPORT':
        return tr('vous a soutenu en regardant une pub : +1 pièce');
      case 'FOLLOW_CANAL':
        return b.isEmpty ? tr('suit votre canal') : '${tr('suit votre canal')} « $b »';
      case 'BOOST_SOUMIS':
        // body : « Publication : titre — 2 semaines »
        return b.isEmpty ? tr('a soumis un boost à valider') : '${tr('a soumis un boost à valider')} : $b';
      case 'STAFF_VERIF':
        return tr('demande la vérification de son identité de vendeur');
      case 'STAFF_FRAUD':
        return b.isEmpty ? tr('a des gains de partage bloqués : détection de fraude à vérifier') : '${tr('a des gains de partage bloqués : détection de fraude à vérifier')} : $b';
      case 'STAFF_ADS':
        // body : « Annonceur · secteur · pays », « Diffuseur · type · pays », « Site web · catégorie · pays », « Annonce gratuite · titre · pays », « Campagne Partage · titre · audience »
        return b.isEmpty ? tr('a envoyé un élément Afrolook Ads à valider') : '${tr('a envoyé un élément Afrolook Ads à valider')} : $b';
      case 'STAFF_DISPUTE':
        return b.isEmpty ? tr('a ouvert un litige sur une commande') : '${tr('a ouvert un litige sur une commande')} « $b »';
      case 'STAFF_PAYMENT':
        // body : « Google : raison » (magasin et erreur de vérification)
        return b.isEmpty ? tr('a un achat de pièces qui n\'a pas pu être vérifié') : '${tr('a un achat de pièces qui n\'a pas pu être vérifié')} : $b';
      case 'CANAL_ADMIN':
        return b.isEmpty ? tr('vous a nommé administrateur de son canal') : '${tr('vous a nommé administrateur de son canal')} « $b »';
      case 'SERVICE':
        return b.isEmpty ? tr('s\'intéresse à votre service') : '${tr('s\'intéresse à votre service')} « $b »';
      case 'LIKE':
        return b.isEmpty ? tr('a aimé votre publication') : null;
      case 'FAVORITE':
        return b.isEmpty ? tr('a ajouté votre publication à ses favoris') : null;
      case 'ABONNER':
        return b.isEmpty ? tr('s\'est abonné à votre compte') : null;
    }
    return null;
  }

  /// Nom lisible d'un type dans le filtre « par type » (le code brut pour les types plus anciens).
  static String typeLabel(String type) => switch (type.toUpperCase()) {
        'POST_REVIEW' => tr('Publications en vérification'),
        'POST_APPROVED' => tr('Publications approuvées'),
        'POST_REFUSED' => tr('Publications refusées'),
        'STAFF_MODERATION' => tr("Publications retenues par l'IA"),
        'VIDEO_REPLY' => tr('Réponses en vidéo'),
        'MENTION' => tr('Mentions'),
        'COMMENT_LIKE' => tr('J\'aime de commentaires'),
        'REPOST' => tr('Republications'),
        'VIRAL' => tr('Posts qui décollent'),
        'SUPPORT' => tr('Soutiens par pub'),
        'FOLLOW_CANAL' => tr('Abonnés de canal'),
        'BOOST_SOUMIS' => tr('Boosts à valider'),
        'STAFF_VERIF' => tr('Identités de vendeurs à vérifier'),
        'STAFF_FRAUD' => tr('Gains bloqués (fraude)'),
        'STAFF_DISPUTE' => tr('Litiges de commande'),
        'STAFF_ADS' => tr('Éléments Afrolook Ads à valider'),
        'STAFF_PAYMENT' => tr('Achats de pièces non vérifiés'),
        'PAY_COINS' => tr('Pièces créditées'),
        'PAY_DEPOSIT' => tr('Recharges reçues'),
        'PAY_FAILED' => tr('Paiements non validés'),
        'PAY_REFUND' => tr('Achats remboursés'),
        'WITHDRAW_SENT' => tr('Demandes de retrait'),
        'WITHDRAW_PAID' => tr('Retraits payés'),
        'WITHDRAW_REJECTED' => tr('Retraits refusés'),
        'CANAL_ADMIN' => tr('Nominations de canal'),
        'SERVICE' => tr('Intérêt pour un service'),
        _ => type,
      };

  /// Icône et couleur (rôle : 0 = danger, 1 = info, 2 = succès, 3 = avertissement) du type de notification.
  static ({IconData icon, int tone})? look(String? type) => switch ((type ?? '').toUpperCase()) {
        'POST_REVIEW' => (icon: Icons.shield_outlined, tone: 3),
        'POST_APPROVED' => (icon: Icons.verified_rounded, tone: 2),
        'POST_REFUSED' => (icon: Icons.cancel_outlined, tone: 0),
        'STAFF_MODERATION' => (icon: Icons.gavel_rounded, tone: 0),
        'VIDEO_REPLY' => (icon: Icons.videocam_outlined, tone: 2),
        'MENTION' => (icon: Icons.alternate_email, tone: 1),
        'COMMENT_LIKE' => (icon: Icons.thumb_up_alt_outlined, tone: 0),
        'REPOST' => (icon: Icons.repeat, tone: 2),
        'REPOST_FEED' => (icon: Icons.repeat, tone: 1),
        'NEWPOST_GROUP' => (icon: Icons.dynamic_feed_outlined, tone: 1),
        'RAPPEL_TRENDING' => (icon: Icons.trending_up_rounded, tone: 3),
        'RAPPEL_ACTIVITE' => (icon: Icons.notifications_active_outlined, tone: 0),
        'RAPPEL_PARTAGE' => (icon: Icons.share_outlined, tone: 2),
        'RAPPEL_TACHES' => (icon: Icons.task_alt_rounded, tone: 2),
        'RAPPEL_STREAK' => (icon: Icons.local_fire_department_outlined, tone: 3),
        'LIVE' => (icon: Icons.live_tv_rounded, tone: 0),
        'VIRAL' => (icon: Icons.local_fire_department, tone: 3),
        'SUPPORT' => (icon: Icons.volunteer_activism, tone: 3),
        'FOLLOW_CANAL' => (icon: Icons.campaign_outlined, tone: 1),
        'BOOST_SOUMIS' => (icon: Icons.rocket_launch_outlined, tone: 3),
        'STAFF_VERIF' => (icon: Icons.badge_outlined, tone: 3),
        'STAFF_FRAUD' => (icon: Icons.shield_outlined, tone: 0),
        'STAFF_DISPUTE' => (icon: Icons.gavel_rounded, tone: 0),
        'STAFF_ADS' => (icon: Icons.storefront_outlined, tone: 3),
        'STAFF_PAYMENT' => (icon: Icons.report_problem_outlined, tone: 0),
        'PAY_COINS' => (icon: Icons.account_balance_wallet_rounded, tone: 2),
        'PAY_DEPOSIT' => (icon: Icons.account_balance_wallet_rounded, tone: 2),
        'PAY_FAILED' => (icon: Icons.error_outline, tone: 0),
        'PAY_REFUND' => (icon: Icons.undo_rounded, tone: 3),
        'WITHDRAW_SENT' => (icon: Icons.north_east_rounded, tone: 1),
        'WITHDRAW_PAID' => (icon: Icons.payments_outlined, tone: 2),
        'WITHDRAW_REJECTED' => (icon: Icons.cancel_outlined, tone: 0),
        'CANAL_ADMIN' => (icon: Icons.admin_panel_settings_outlined, tone: 1),
        'SERVICE' => (icon: Icons.handyman, tone: 2),
        'LIKE' => (icon: Icons.favorite, tone: 0),
        'REPLY' => (icon: Icons.reply, tone: 1),
        'GROUP_MESSAGE' => (icon: Icons.groups_2_outlined, tone: 1),
        'DEFI_LAUNCH' => (icon: Icons.emoji_events_outlined, tone: 3),
        'DEFI_END' => (icon: Icons.flag_outlined, tone: 3),
        'DEFI_VOTE' => (icon: Icons.how_to_vote_outlined, tone: 1),
        'DEFI_VOTE_CREATOR' => (icon: Icons.how_to_vote_outlined, tone: 1),
        'DEFI_WIN' => (icon: Icons.emoji_events, tone: 2),
        _ => null,
      };
}
