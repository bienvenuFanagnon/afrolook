import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'cinema_money.dart';

import '../../services/api/cinema_api.dart';
import '../../services/api/users_api.dart';
import '../../services/api/users_mapper.dart';
import '../../theme/app_colors.dart';
import '../user/otherUser/otherUser.dart';

/// Gestion des créateurs de Cartoon Cinéma (19/12/2026) : valider, refuser, suspendre ; ouvrir le profil de la personne (pour lui écrire) ;
/// retirer ou remettre une vidéo ; régler les gains publicitaires d'un mois terminé.
class CinemaCreatorsAdminPage extends StatefulWidget {
  const CinemaCreatorsAdminPage({super.key});

  @override
  State<CinemaCreatorsAdminPage> createState() => _CinemaCreatorsAdminPageState();
}

class _CinemaCreatorsAdminPageState extends State<CinemaCreatorsAdminPage> {
  List<Map<String, dynamic>>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await CinemaApi.adminCreators();
      if (mounted) setState(() {
        _items = r;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        iconTheme: IconThemeData(color: c.textPrimary),
        title: Text('Créateurs', style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800)),
        actions: [
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaCashoutsPage())), child: const Text('Encaissements')),
          TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaSettlementPage())), child: const Text('Gains du mois')),
        ],
      ),
      body: _items == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!, style: TextStyle(color: c.danger)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(children: [
                if (_items!.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Aucune demande pour le moment.', style: TextStyle(color: c.textSecondary))),
                for (final p in _items!)
                  ListTile(
                    title: Text('${p['display_name']} · @${p['username'] ?? ''}', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
                    subtitle: Text('${_status('${p['status']}')} · ${p['titles']} titre(s) · solde ${cinemaCoinsText(p['balance_xof'])}', style: TextStyle(color: p['status'] == 'pending' ? c.primary : c.textSecondary, fontSize: 12.5)),
                    trailing: Icon(Icons.chevron_right_rounded, color: c.textSecondary),
                    onTap: () async {
                      await Navigator.push(context, MaterialPageRoute(builder: (_) => _CreatorDetailPage(profile: p)));
                      _load();
                    },
                  ),
              ]),
            ),
    );
  }

  static String _status(String s) => const {'pending': 'À valider', 'approved': 'Validé', 'rejected': 'Refusé', 'suspended': 'Suspendu'}[s] ?? s;
}

class _CreatorDetailPage extends StatefulWidget {
  const _CreatorDetailPage({required this.profile});

  final Map<String, dynamic> profile;

  @override
  State<_CreatorDetailPage> createState() => _CreatorDetailPageState();
}

class _CreatorDetailPageState extends State<_CreatorDetailPage> {
  late String _status = '${widget.profile['status']}';
  late bool _certified = widget.profile['certified'] == true;
  List<Map<String, dynamic>> _episodes = const [];
  Map<String, dynamic>? _detail;

  String get _id => '${widget.profile['user_id']}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  /// Ouvre le lien d'extrait saisi par le créateur (sans « https:// » on l'ajoute).
  Future<void> _openSample(String raw) async {
    var t = raw.trim();
    if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*://').hasMatch(t)) t = 'https://$t';
    final uri = Uri.tryParse(t);
    var ok = false;
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    if (!ok && mounted) _toast("Impossible d'ouvrir ce lien. Utilisez le bouton Copier.");
  }

  Future<void> _load() async {
    try {
      final r = await CinemaApi.adminCreatorEpisodes(_id);
      final detail = await CinemaApi.adminCreator(_id);
      if (mounted) {
        setState(() {
          _episodes = r;
          _detail = detail;
        });
      }
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    }
  }

  Future<String?> _askReason(String title) {
    final text = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: text, maxLength: 300, maxLines: 3, decoration: const InputDecoration(labelText: 'Motif (envoyé à la personne)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Annuler')),
          FilledButton(onPressed: () => text.text.trim().isEmpty ? null : Navigator.pop(ctx, text.text.trim()), child: const Text('Confirmer')),
        ],
      ),
    );
  }

  Future<void> _decide(String decision) async {
    String? reason;
    if (decision == 'reject' || decision == 'suspend') {
      reason = await _askReason(decision == 'reject' ? 'Refuser la demande' : 'Suspendre et geler le solde');
      if (reason == null) return;
    }
    try {
      await CinemaApi.adminDecide(_id, decision, reason: reason);
      if (!mounted) return;
      setState(() => _status = switch (decision) { 'reject' => 'rejected', 'suspend' => 'suspended', _ => 'approved' });
      _toast('Enregistré. La personne est prévenue.');
      _load();
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    }
  }

  Future<void> _block(Map<String, dynamic> e) async {
    final blocked = e['blocked'] != true;
    String? reason;
    if (blocked) {
      reason = await _askReason('Retirer cette vidéo');
      if (reason == null) return;
    }
    try {
      await CinemaApi.adminBlock('${e['id']}', blocked, reason: reason);
      _load();
    } catch (err) {
      if (mounted) _toast(CinemaApi.message(err));
    }
  }

  Future<void> _delete(Map<String, dynamic> e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer cette vidéo ?'),
        content: const Text('Elle disparaît du Cinéma. Pour la retirer sans la supprimer, utilisez « Retirer ».'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await CinemaApi.deleteEpisode('${e['id']}');
      _load();
    } catch (err) {
      if (mounted) _toast(CinemaApi.message(err));
    }
  }

  Future<void> _openProfile() async {
    try {
      final j = await UsersApi.publicProfile(_id);
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute(builder: (_) => OtherUserPage(otherUser: userFromApi(j))));
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    }
  }

  /// Gains, mouvements (avec la transaction de chaque encaissement) et signalements du profil.
  List<Widget> _money(AppColors c) {
    final e = Map<String, dynamic>.from(_detail!['earnings'] as Map);
    final entries = (_detail!['entries'] as List? ?? const []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
    final reports = (_detail!['reports'] as List? ?? const []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
    final profile = Map<String, dynamic>.from(_detail!['profile'] as Map);
    Widget row(String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(color: c.textSecondary, fontSize: 13))),
            Text(value, style: TextStyle(color: c.textPrimary, fontSize: 13.5, fontWeight: FontWeight.w800)),
          ]),
        );
    Text head(String t) => Text(t, style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900));
    return [
      const SizedBox(height: 8),
      head('Gains'),
      row('Solde Cinéma${e['frozen'] == true ? ' (gelé)' : ''}', cinemaCoinsText(e['balance_xof'])),
      row('Déjà encaissé', cinemaCoinsText(e['cashed_total_xof'])),
      row('Gains publicitaires', cinemaCoinsText(e['ads_total_xof'])),
      row('Gains des achats (${e['sales_count']})', cinemaCoinsText(e['sales_total_xof'])),
      row('Vues rémunérées : ce mois / au total', '${e['views_month']} / ${e['views_total']}'),
      row('Abonnés', '${profile['followers_count'] ?? 0}'),
      const SizedBox(height: 10),
      head('Transactions (${entries.length})'),
      if (entries.isEmpty) Text('Aucune pour le moment.', style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
      for (final x in entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          leading: Icon(x['kind'] == 'cashout' ? Icons.north_east_rounded : Icons.south_west_rounded, color: x['kind'] == 'cashout' ? c.danger : c.success, size: 20),
          title: Text('${_kind('${x['kind']}')}${x['title'] != null ? ' · ${x['title']}' : ''}', style: TextStyle(color: c.textPrimary, fontSize: 13.5)),
          subtitle: SelectableText('${_when(x['created_at'])}${x['transaction_id'] != null ? ' · transaction ${x['transaction_id']}' : ''}', style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
          trailing: Text(cinemaCoinsText(x['amount_xof']), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
        ),
      if (reports.isNotEmpty) ...[
        const SizedBox(height: 8),
        head('Signalements (${reports.length})'),
        for (final r in reports)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text('${r['name']} : ${r['reason']}', style: TextStyle(color: c.danger, fontSize: 12.5))),
      ],
      const SizedBox(height: 8),
    ];
  }

  static String _kind(String k) => const {'cashout': 'Encaissement', 'sale': 'Achat en pièces', 'ads': 'Gains publicitaires'}[k] ?? k;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final p = widget.profile;
    Text line(String t) => Text(t, style: TextStyle(color: c.textSecondary, fontSize: 13));
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, iconTheme: IconThemeData(color: c.textPrimary), title: Text('${p['display_name']}', style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        line('@${p['username'] ?? ''} · ${_CinemaCreatorsAdminPageState._status(_status)}'),
        const SizedBox(height: 6),
        SelectableText('${p['about']}', style: TextStyle(color: c.textPrimary)),
        const SizedBox(height: 6),
        if (p['country'] != null) line('Pays : ${p['country']}'),
        if (p['whatsapp'] != null) SelectableText('WhatsApp : ${p['whatsapp']}', style: TextStyle(color: c.textSecondary, fontSize: 13)),
        if (p['sample_url'] != null && '${p['sample_url']}'.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(
                child: InkWell(
                  onTap: () => _openSample('${p['sample_url']}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text('Extrait : ${p['sample_url']}', style: TextStyle(color: c.accentText, fontSize: 13, decoration: TextDecoration.underline)),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Copier le lien',
                icon: Icon(Icons.copy_rounded, size: 18, color: c.textSecondary),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: '${p['sample_url']}'));
                  if (mounted) _toast('Lien copié.');
                },
              ),
            ]),
          ),
        const SizedBox(height: 10),
        OutlinedButton.icon(onPressed: _openProfile, icon: const Icon(Icons.person_rounded), label: const Text('Voir son profil et lui écrire')),
        Wrap(spacing: 8, children: [
          if (_status == 'pending' || _status == 'rejected') FilledButton(onPressed: () => _decide('approve'), child: const Text('Valider')),
          if (_status == 'pending') OutlinedButton(onPressed: () => _decide('reject'), child: const Text('Refuser')),
          if (_status == 'approved') OutlinedButton(onPressed: () => _decide('suspend'), child: const Text('Suspendre')),
          if (_status == 'suspended') FilledButton(onPressed: () => _decide('reactivate'), child: const Text('Réactiver')),
        ]),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Profil certifié', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
          subtitle: Text('Un badge s\'affiche à côté de son nom.', style: TextStyle(color: c.textSecondary, fontSize: 12)),
          value: _certified,
          onChanged: (v) async {
            try {
              await CinemaApi.adminCertify(_id, v);
              if (mounted) setState(() => _certified = v);
            } catch (e) {
              if (mounted) _toast(CinemaApi.message(e));
            }
          },
        ),
        if (_detail != null) ..._money(c),
        const SizedBox(height: 8),
        Text('Ses vidéos (${_episodes.length})', style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900)),
        for (final e in _episodes)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${e['title_name']} · Ép. ${e['number']} · ${e['name']}', style: TextStyle(color: c.textPrimary, fontSize: 13.5)),
            subtitle: Text(
              e['blocked'] == true ? 'Retirée : ${e['block_reason'] ?? ''}' : '${e['status'] == 'ready' ? 'En ligne' : 'En préparation'} · ${e['views_count']} vues${(e['reports_count'] ?? 0) > 0 ? ' · ${e['reports_count']} signalement(s)' : ''}',
              style: TextStyle(color: e['blocked'] == true || (e['reports_count'] ?? 0) > 0 ? c.danger : c.textSecondary, fontSize: 12),
            ),
            trailing: Wrap(children: [
              TextButton(onPressed: () => _block(e), child: Text(e['blocked'] == true ? 'Remettre' : 'Retirer')),
              IconButton(icon: const Icon(Icons.delete_outline_rounded), onPressed: () => _delete(e)),
            ]),
          ),
      ]),
    );
  }
}

/// Date courte d'un mouvement (heure locale).
String _when(Object? raw) {
  final d = DateTime.tryParse('$raw'.replaceFirst(' ', 'T'))?.toLocal();
  if (d == null) return '$raw';
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
}

/// Tous les encaissements des créateurs, avec les totaux.
class CinemaCashoutsPage extends StatefulWidget {
  const CinemaCashoutsPage({super.key});

  @override
  State<CinemaCashoutsPage> createState() => _CinemaCashoutsPageState();
}

class _CinemaCashoutsPageState extends State<CinemaCashoutsPage> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await CinemaApi.adminCashouts();
      if (mounted) {
        setState(() {
          _data = r;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final items = (_data?['items'] as List? ?? const []).map((x) => Map<String, dynamic>.from(x as Map)).toList();
    Widget total(String label, Object? value) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
          child: Row(children: [
            Expanded(child: Text(label, style: TextStyle(color: c.textSecondary, fontSize: 13))),
            Text(cinemaCoinsText(value ?? 0), style: TextStyle(color: c.textPrimary, fontSize: 15, fontWeight: FontWeight.w900)),
          ]),
        );
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, iconTheme: IconThemeData(color: c.textPrimary), title: Text('Encaissements des créateurs', style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800))),
      body: _data == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!, style: TextStyle(color: c.danger)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.only(top: 10), children: [
                total('Encaissé ce mois', _data!['cashed_month_xof']),
                total('Encaissé au total', _data!['cashed_total_xof']),
                total('Soldes pas encore encaissés', _data!['owed_total_xof']),
                const Divider(),
                if (items.isEmpty) Padding(padding: const EdgeInsets.all(24), child: Text('Aucun encaissement pour le moment.', style: TextStyle(color: c.textSecondary))),
                for (final x in items)
                  ListTile(
                    title: Text('${x['display_name'] ?? ''} · @${x['username'] ?? ''}', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800, fontSize: 14)),
                    subtitle: SelectableText('${_when(x['created_at'])} · transaction ${x['transaction_id'] ?? ''}', style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
                    trailing: Text(cinemaCoinsText(x['amount_xof']), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w900)),
                  ),
              ]),
            ),
    );
  }
}

/// Règlement des gains publicitaires : revenus réels d'un mois terminé, aperçu du partage, puis validation (une seule fois par mois).
class CinemaSettlementPage extends StatefulWidget {
  const CinemaSettlementPage({super.key});

  @override
  State<CinemaSettlementPage> createState() => _CinemaSettlementPageState();
}

class _CinemaSettlementPageState extends State<CinemaSettlementPage> {
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _preview;
  final _revenue = TextEditingController();
  late String _month = () {
    final n = DateTime.now().toUtc();
    final last = DateTime.utc(n.year, n.month - 1);
    return '${last.year}-${last.month.toString().padLeft(2, '0')}';
  }();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _toast(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<void> _load() async {
    try {
      final r = await CinemaApi.adminSettlements();
      if (mounted) setState(() => _data = r);
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    }
  }

  Future<void> _run({required bool preview}) async {
    final amount = int.tryParse(_revenue.text.replaceAll(RegExp(r'\s'), ''));
    if (amount == null) {
      _toast('Saisissez les revenus du mois en francs.');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await CinemaApi.adminSettle(_month, amount, preview: preview);
      if (!mounted) return;
      setState(() => _preview = preview ? r : null);
      if (!preview) {
        _toast('Mois réglé : les soldes Cinéma sont crédités.');
        _load();
      }
    } catch (e) {
      if (mounted) _toast(CinemaApi.message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final months = [for (var i = 1; i <= 6; i++) DateTime.utc(DateTime.now().toUtc().year, DateTime.now().toUtc().month - i)]
        .map((d) => '${d.year}-${d.month.toString().padLeft(2, '0')}').toList();
    final lines = ((_preview?['lines'] as List?) ?? const []).whereType<Map>().toList();
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, iconTheme: IconThemeData(color: c.textPrimary), title: Text('Gains du mois', style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        Text('Saisissez les revenus réels du Cinéma pour un mois terminé (publicités). L\'aperçu montre ce que chaque créateur recevra ; rien n\'est crédité avant la validation.',
            style: TextStyle(color: c.textSecondary, fontSize: 13)),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(value: _month, items: [for (final m in months) DropdownMenuItem(value: m, child: Text(m))], onChanged: (v) => setState(() {
          _month = v ?? _month;
          _preview = null;
        })),
        TextField(controller: _revenue, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Revenus du Cinéma ce mois-là (F CFA)'), onChanged: (_) => setState(() => _preview = null)),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _busy ? null : () => _run(preview: true), child: const Text('Voir l\'aperçu')),
        if (_preview != null) ...[
          const SizedBox(height: 8),
          Text('${_preview!['total_views']} vues rémunérées · ${cinemaCoinsText(_preview!['per_thousand_xof'])} pour 1 000 vues', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800)),
          for (final l in lines) ListTile(contentPadding: EdgeInsets.zero, title: Text('${l['name'] ?? l['creator_id']}', style: TextStyle(color: c.textPrimary)), subtitle: Text('${l['views']} vues', style: TextStyle(color: c.textSecondary)), trailing: Text(cinemaCoinsText(l['amount_xof']), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w800))),
          FilledButton(onPressed: _busy ? null : () => _run(preview: false), child: const Text('Valider et créditer (une seule fois)')),
        ],
        const SizedBox(height: 16),
        Text('Mois déjà réglés', style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w900)),
        for (final s in ((_data?['items'] as List?) ?? const []).whereType<Map>())
          ListTile(contentPadding: EdgeInsets.zero, title: Text('${s['month']}', style: TextStyle(color: c.textPrimary)), subtitle: Text('${s['revenue_xof']} F de revenus · ${s['total_views']} vues · ${cinemaCoinsText(s['per_thousand_xof'])} pour 1 000 vues', style: TextStyle(color: c.textSecondary, fontSize: 12.5))),
      ]),
    );
  }
}
