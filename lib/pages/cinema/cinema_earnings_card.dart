import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../services/api/cinema_api.dart';
import '../../theme/app_colors.dart';
import 'cinema_creator_page.dart';
import 'cinema_money.dart';

/// Carte « Gains Cinéma » de la page Monétisation (19/12/2026) : solde à part, encaissement vers le solde de retrait. Invisible sans profil créateur.
class CinemaEarningsCard extends StatefulWidget {
  const CinemaEarningsCard({super.key, this.onCashed});

  final VoidCallback? onCashed;

  @override
  State<CinemaEarningsCard> createState() => _CinemaEarningsCardState();
}

class _CinemaEarningsCardState extends State<CinemaEarningsCard> {
  Map<String, dynamic>? _data;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await CinemaApi.creatorEarnings();
      if (mounted) setState(() => _data = d);
    } catch (_) {}   // sans réponse, la page Monétisation reste utilisable
  }

  int _n(String key) => ((_data?[key] as num?) ?? 0).toInt();

  Future<void> _cash() async {
    final balance = _n('balance_xof');
    final balanceCoins = cinemaCoins(balance);
    final amount = TextEditingController(text: '$balanceCoins');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Encaisser mes gains Cinéma')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(ctx.tr('Le montant passe sur votre solde de retrait.')),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: ctx.tr('Montant (pièces)'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Annuler'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Encaisser'))),
        ],
      ),
    );
    final value = int.tryParse(amount.text.replaceAll(RegExp(r'\s'), ''));
    if (ok != true || value == null || !mounted) return;
    // tout le solde : le montant exact du registre ; sinon la conversion, arrondie vers le bas
    final xof = value >= balanceCoins ? balance : cinemaXof(value);
    if (xof < 1) return;
    setState(() => _busy = true);
    final done = context.tr('{n} pièces ajoutées à votre solde de retrait.', {'n': cinemaCoinsNumber(xof)});
    final messenger = ScaffoldMessenger.of(context);
    try {
      await CinemaApi.creatorCash(xof, 'cine-${DateTime.now().microsecondsSinceEpoch}');
      messenger.showSnackBar(SnackBar(content: Text(done)));
      await _load();
      widget.onCashed?.call();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(CinemaApi.message(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_data == null) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final balance = _n('balance_xof');
    final min = _n('min_cashout_xof');
    final frozen = _data!['frozen'] == true;
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(color: c.textSecondary, fontSize: 12.5))),
            Text(value, style: TextStyle(color: c.textPrimary, fontSize: 13, fontWeight: FontWeight.w800)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(top: 20),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Icon(Icons.video_camera_front_rounded, color: c.accentText),
          const SizedBox(width: 8),
          Expanded(child: Text(context.tr('Gains Cinéma'), style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900))),
          Text(context.tr('{n} pièces', {'n': cinemaCoinsNumber(balance)}), style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w900)),
        ]),
        const SizedBox(height: 8),
        line(context.tr('Vues rémunérées ce mois'), '${_n('views_month')}'),
        line(context.tr('Gains publicitaires reçus'), context.tr('{n} pièces', {'n': cinemaCoinsNumber(_n('ads_total_xof'))})),
        line(context.tr('Gains des achats'), context.tr('{n} pièces', {'n': cinemaCoinsNumber(_n('sales_total_xof'))})),
        line(context.tr('Déjà encaissé'), context.tr('{n} pièces', {'n': cinemaCoinsNumber(_n('cashed_total_xof'))})),
        if (_n('last_per_thousand_xof') > 0) line(context.tr('Dernier mois réglé : prix pour 1 000 vues'), context.tr('{n} pièces', {'n': cinemaCoinsNumber(_n('last_per_thousand_xof'))})),
        const SizedBox(height: 10),
        if (frozen)
          Text(context.tr('Votre solde Cinéma est gelé.'), style: TextStyle(color: c.danger, fontSize: 12.5))
        else
          FilledButton(
            onPressed: _busy || balance < min ? null : _cash,
            child: Text(balance < min ? context.tr('Encaissement à partir de {n} pièces', {'n': cinemaCoinsNumber(min)}) : context.tr('Encaisser')),
          ),
        TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaCreatorPage())), child: Text(context.tr('Mon espace créateur'))),
      ]),
    );
  }
}
