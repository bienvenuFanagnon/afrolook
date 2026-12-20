import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/tr.dart';
import '../pages/share/share_earn_page.dart';
import '../services/share/share_service.dart';
import '../theme/app_colors.dart';

/// Fenêtre de promotion des campagnes « Partage et gagne » (20/12/2026) : de temps en temps à l'ouverture, les campagnes récentes à partager pour gagner de l'argent.
class SharePromo {
  SharePromo._();

  static const _lastKey = 'share_promo_last';
  static const _seenKey = 'share_promo_seen';

  /// Jamais deux fois en 6 heures. Ensuite : dès qu'une campagne n'a pas encore été montrée, sinon au plus une fois tous les 3 jours.
  static bool shouldShow({required DateTime now, required DateTime? last, required Set<String> seen, required List<String> ids}) {
    if (ids.isEmpty) return false;
    if (last == null) return true;
    final since = now.difference(last);
    if (since < const Duration(hours: 6)) return false;
    return ids.any((id) => !seen.contains(id)) || since >= const Duration(days: 3);
  }

  static Future<void> maybeShow(BuildContext context) async {
    try {
      final sp = await SharedPreferences.getInstance();
      final ms = sp.getInt(_lastKey);
      final last = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
      if (last != null && DateTime.now().difference(last) < const Duration(hours: 6)) return;
      final items = await ShareService.highlights();
      final ids = [for (final i in items) i.id];
      final seen = (sp.getStringList(_seenKey) ?? const <String>[]).toSet();
      if (!shouldShow(now: DateTime.now(), last: last, seen: seen, ids: ids)) return;
      // seulement sur l'accueil : jamais par-dessus une page ouverte entre-temps (lien, notification)
      if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
      await sp.setInt(_lastKey, DateTime.now().millisecondsSinceEpoch);
      await sp.setStringList(_seenKey, {...ids, ...seen}.take(60).toList());
      if (!context.mounted) return;
      final go = await showModalBottomSheet<bool>(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => SharePromoSheet(items: items.take(3).toList()));
      if (go == true && context.mounted) await Navigator.push(context, MaterialPageRoute(builder: (_) => const ShareEarnPage()));
    } catch (_) {
      // hors ligne ou serveur sans cette liste : pas de fenêtre
    }
  }
}

class SharePromoSheet extends StatelessWidget {
  const SharePromoSheet({super.key, required this.items});
  final List<SharePromoItem> items;

  String _f(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(color: c.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.primary, c.primary.withValues(alpha: 0.75)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.campaign_rounded, color: Colors.white, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(context.tr('Partagez et gagnez de l\'argent'), style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(context.tr('Nouvelles campagnes : chaque clic valide sur votre lien est payé. Les premiers à partager en profitent le plus.'), style: const TextStyle(color: Colors.white, fontSize: 13)),
                ]),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white)),
            ]),
          ),
          Flexible(
            child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(14, 12, 14, 4), children: [for (final i in items) _card(context, c, i)]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Column(children: [
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(backgroundColor: c.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                  icon: const Icon(Icons.share_rounded),
                  label: Text(context.tr('Partager et gagner'), style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              TextButton(onPressed: () => Navigator.pop(context), child: Text(context.tr('Plus tard'), style: TextStyle(color: c.textSecondary))),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _card(BuildContext context, AppColors c, SharePromoItem i) => InkWell(
        onTap: () => Navigator.pop(context, true),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: c.background, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.primary.withValues(alpha: 0.25))),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 84,
                height: 84,
                child: Stack(fit: StackFit.expand, children: [
                  CachedNetworkImage(imageUrl: i.image, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(color: c.surface, child: Icon(Icons.campaign_rounded, color: c.primary))),
                  if (i.video) const Center(child: Icon(Icons.play_arrow_rounded, color: Colors.white, size: 34)),
                ]),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (i.brand.isNotEmpty) Text(i.brand, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textSecondary, fontSize: 12)),
                Text(i.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textPrimary, fontSize: 14, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(context.tr('{f} F par clic valide', {'f': _f(i.fcfaPerClick)}), style: TextStyle(color: c.primary, fontSize: 13, fontWeight: FontWeight.w900)),
                if (i.totalSharers > 0) Text(i.totalSharers == 1 ? context.tr('1 personne la partage déjà') : context.tr('{n} personnes la partagent déjà', {'n': '${i.totalSharers}'}), style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
              ]),
            ),
          ]),
        ),
      );
}
