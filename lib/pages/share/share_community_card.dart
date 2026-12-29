import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/tr.dart';
import '../../services/share/share_service.dart';
import '../../theme/app_colors.dart';
import 'share_earn_page.dart';

/// Bloc « La communauté Afrolook Ads » (maquette validée le 29/12/2026) en haut de la page « Travaille et gagne de l'argent » :
/// nombre de partageurs, audience totale, argent investi par les annonceurs, trois meilleurs partageurs récents, et deux boutons
/// (devenir partageur, devenir annonceur). Aucun gain total versé n'est affiché. Rien ne s'affiche tant que le serveur n'a pas répondu.
class ShareCommunityCard extends StatefulWidget {
  const ShareCommunityCard({super.key, this.initialCommunity, this.initialBoard});

  /// Valeurs déjà connues (tests) : sans elles, le bloc les demande au serveur.
  final ShareCommunity? initialCommunity;
  final ShareLeaderboard? initialBoard;

  @override
  State<ShareCommunityCard> createState() => _ShareCommunityCardState();
}

class _ShareCommunityCardState extends State<ShareCommunityCard> {
  static final NumberFormat _n = NumberFormat.decimalPattern('fr');
  ShareCommunity? _community;
  ShareLeaderboard? _board;

  @override
  void initState() {
    super.initState();
    _community = widget.initialCommunity;
    _board = widget.initialBoard;
    if (_community != null) return;
    ShareService.community().then((v) {
      if (mounted) setState(() => _community = v);
    }).catchError((_) {});
    ShareService.leaderboard().then((v) {
      if (mounted) setState(() => _board = v);
    }).catchError((_) {});
  }

  Widget _figure(AppColors c, String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 6),
          decoration: BoxDecoration(color: c.surfaceVariant, borderRadius: BorderRadius.circular(10)),
          child: Column(children: [
            FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.w900))),
            const SizedBox(height: 2),
            Text(label, textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 11, height: 1.25)),
          ]),
        ),
      );

  Widget _row(AppColors c, ShareRankEntry e) {
    final first = e.rank == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: first ? c.accent : c.surfaceVariant, shape: BoxShape.circle),
          child: Text('${e.rank}', style: TextStyle(color: first ? c.onAccent : c.textSecondary, fontSize: 12, fontWeight: FontWeight.w900)),
        ),
        const SizedBox(width: 8),
        CircleAvatar(
          radius: 13,
          backgroundColor: c.surfaceVariant,
          backgroundImage: e.avatar.startsWith('https://') ? CachedNetworkImageProvider(e.avatar) : null,
          child: e.avatar.startsWith('https://') ? null : Icon(Icons.person_rounded, size: 15, color: c.textSecondary),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(e.username, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w700))),
        Text(context.tr('{n} visites', {'n': _n.format(e.visits)}), style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
        const SizedBox(width: 10),
        SizedBox(width: 56, child: Text('${_n.format(e.fcfa.round())} F', textAlign: TextAlign.right, style: TextStyle(color: c.primary, fontSize: 13.5, fontWeight: FontWeight.w900))),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final com = _community;
    if (com == null || com.sharers <= 0) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final top = (_board?.top ?? const <ShareRankEntry>[]).take(3).toList();
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.primary, width: 1.5)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.groups_rounded, color: c.primary, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(context.tr('La communauté Afrolook Ads'), style: TextStyle(color: c.textPrimary, fontSize: 14.5, fontWeight: FontWeight.w800))),
        ]),
        const SizedBox(height: 8),
        IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _figure(c, _n.format(com.sharers), context.tr('partageurs')),
          const SizedBox(width: 6),
          if (com.audience > 0) ...[
            _figure(c, _n.format(com.audience), context.tr('personnes d\'audience')),
            const SizedBox(width: 6),
          ],
          if (com.invested > 0) _figure(c, '${_n.format(com.invested)} F', context.tr('investis par les annonceurs')),
        ])),
        if (top.length >= 3) ...[
          const SizedBox(height: 8),
          Text(context.tr('Meilleurs partageurs en cours'), style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
          const SizedBox(height: 4),
          for (final e in top) _row(c, e),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 30), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShareEarnPage())),
              child: Text(context.tr('Voir tout le classement'), style: TextStyle(color: c.primary, fontSize: 12.5, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
        const SizedBox(height: 4),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: c.primary, foregroundColor: c.onPrimary, padding: const EdgeInsets.symmetric(vertical: 9)),
              icon: const Icon(Icons.share_rounded, size: 16),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(context.tr('Devenir partageur'))),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ShareEarnPage())),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: c.primary, side: BorderSide(color: c.primary), padding: const EdgeInsets.symmetric(vertical: 9)),
              icon: const Icon(Icons.campaign_rounded, size: 16),
              label: FittedBox(fit: BoxFit.scaleDown, child: Text(context.tr('Devenir annonceur'))),
              onPressed: () {
                final fr = Localizations.localeOf(context).languageCode == 'fr';
                launchUrl(Uri.parse(fr ? 'https://afrolookmedia.com/ads/' : 'https://afrolookmedia.com/en/ads/'), mode: LaunchMode.externalApplication);
              },
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Text(context.tr('Partageur : gagne à chaque visite. Annonceur : fais connaître ta marque.'), textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 11, height: 1.3)),
      ]),
    );
  }
}
