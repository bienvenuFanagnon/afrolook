import 'dart:async';

import 'package:afrotok/services/api/ads_wallet_api.dart';
import 'package:afrotok/services/apple_iap_service.dart';
import 'package:afrotok/services/google_play_iap_service.dart';
import 'package:afrotok/theme/app_colors.dart';
import 'package:afrotok/utils/payment_region.dart';
import 'package:afrotok/utils/platform_guard.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Solde ANNONCEUR (FCFA) de la régie Afrolook Ads : consultation et recharge par Google Play (Android) ou App Store (iPhone).
///
/// C'est le même solde que sur le site afrolookmedia.com/ads (même compte, même e-mail). Il est strictement séparé du portefeuille de l'application
/// (pièces, gains à retirer, dépôt) : il ne se retire pas, ne se convertit pas en pièces, ne sert qu'à payer des publicités. Le montant crédité est décidé
/// par le serveur ; en cas d'erreur, message + « Réessayer », jamais de repli.
class AdvertiserWalletPage extends StatefulWidget {
  const AdvertiserWalletPage({super.key});

  @override
  State<AdvertiserWalletPage> createState() => _AdvertiserWalletPageState();
}

class _AdvertiserWalletPageState extends State<AdvertiserWalletPage> {
  static final NumberFormat _n = NumberFormat.decimalPattern('fr');
  static String _xof(num v) => '${_n.format(v.round())} FCFA';

  final GooglePlayIapService _iap = GooglePlayIapService.instance;
  final AppleIapService _apple = AppleIapService.instance;
  StreamSubscription<dynamic>? _eventsSub;

  bool _loading = true;
  String? _error;
  int _balance = 0;
  List<Map<String, dynamic>> _transactions = [];

  bool get _canRecharge => PaymentRegion.isAndroid || kIsAppleStore;

  // Android : Google Play ; iPhone : App Store. Mêmes écrans, même solde annonceur.
  ChangeNotifier get _store => kIsAppleStore ? _apple : _iap;
  List<ProductDetails> get _products => kIsAppleStore ? _apple.adsProducts : _iap.adsProducts;
  bool get _loadingProducts => kIsAppleStore ? _apple.loadingAdsProducts : _iap.loadingAdsProducts;
  bool get _storeAvailable => kIsAppleStore ? _apple.storeAvailable : _iap.storeAvailable;
  String? get _purchasingId => kIsAppleStore ? _apple.purchasingProductId : _iap.purchasingProductId;
  Future<void> _loadProducts() => kIsAppleStore ? _apple.loadAdsProducts() : _iap.loadAdsProducts();
  Future<void> _buy(ProductDetails p) => kIsAppleStore ? _apple.buyForAds(p) : _iap.buyForAds(p);   // mêmes produits que les pièces, mais l'achat est destiné au solde annonceur
  String get _storeName => kIsAppleStore ? 'App Store' : 'Google Play';

  @override
  void initState() {
    super.initState();
    _load();
    if (_canRecharge) {
      if (kIsAppleStore) {
        _apple.start();
        _eventsSub = _apple.events.listen((e) => _onStoreEvent(e.adsTopup, e.type.name, e.adsCreditedXof, e.adsBalanceXof, e.message));
      } else {
        _iap.start();
        _eventsSub = _iap.events.listen((e) => _onStoreEvent(e.adsTopup, e.type.name, e.adsCreditedXof, e.adsBalanceXof, e.message));
      }
      _store.addListener(_onServiceChanged);
      _loadProducts();
    }
  }

  @override
  void dispose() {
    if (_canRecharge) _store.removeListener(_onServiceChanged);
    _eventsSub?.cancel();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final w = await AdsWalletApi.instance.wallet();
      if (!mounted) return;
      setState(() {
        _balance = (w['balanceXof'] as num?)?.toInt() ?? 0;
        _transactions = ((w['transactions'] as List?) ?? const []).whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = AdsWalletApi.message(e);
        _loading = false;
      });
    }
  }

  void _onStoreEvent(bool adsTopup, String type, int creditedXof, int balanceXof, String message) {
    if (!mounted || !adsTopup && type != 'pending') return;   // les achats de pièces ont leur propre écran
    switch (type) {
      case 'success':
        setState(() => _balance = balanceXof > 0 ? balanceXof : _balance);
        _load();
        _showMessage('Recharge réussie', '${_xof(creditedXof)} ont été ajoutés à ton solde annonceur.');
        break;
      case 'error':
        _showMessage('Recharge non finalisée', message);
        break;
      case 'pending':
        if (_purchasingId != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
        break;
      default:
        break;
    }
  }

  void _showMessage(String title, String message) {
    final c = AppColors.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.bold)),
        content: Text(message, style: TextStyle(color: c.textSecondary)),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  String _kind(String? k) => switch (k) {
        'topup' => 'Recharge',
        'spend' => 'Publicité payée',
        'refund' => 'Remboursement',
        'adjustment' => 'Ajustement',
        _ => 'Mouvement',
      };

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Solde annonceur'),
        backgroundColor: c.surface,
        foregroundColor: c.textPrimary,
        elevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary)),
                      const SizedBox(height: 14),
                      ElevatedButton(onPressed: _load, child: const Text('Réessayer')),
                    ]),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                    children: [
                      _balanceCard(c),
                      const SizedBox(height: 14),
                      _notice(c),
                      const SizedBox(height: 18),
                      if (_canRecharge) ..._rechargeSection(c),
                      const SizedBox(height: 22),
                      _history(c),
                    ],
                  ),
                ),
    );
  }

  Widget _balanceCard(AppColors c) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Mon solde annonceur', style: TextStyle(color: c.textSecondary, fontSize: 13)),
          const SizedBox(height: 6),
          Text(_xof(_balance), style: TextStyle(color: c.textPrimary, fontSize: 30, fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _notice(AppColors c) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: c.surfaceVariant, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.info_outline_rounded, size: 20, color: c.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Recharge ton solde annonceur : il sert à payer tes publicités sur Afrolook Ads.',
              style: TextStyle(color: c.textSecondary, fontSize: 13, height: 1.35),
            ),
          ),
        ]),
      );

  List<Widget> _rechargeSection(AppColors c) {
    final items = <Widget>[
      Text('Recharger avec ' + _storeName, style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
    ];
    if (_loadingProducts && _products.isEmpty) {
      items.add(const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())));
    } else if (!_storeAvailable || _products.isEmpty) {
      items.add(Text('La recharge par ' + _storeName + ' n\'est pas disponible pour le moment. Réessaie plus tard.', style: TextStyle(color: c.textSecondary)));
      items.add(TextButton(onPressed: _loadProducts, child: const Text('Réessayer')));
    } else {
      for (final p in _products) {
        final busy = _purchasingId == p.id;
        items.add(Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border)),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_xof(GooglePlayIapService.adsCreditXof(p.id)), style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.bold)),
                  Text('de solde annonceur', style: TextStyle(color: c.textSecondary, fontSize: 12)),
                ]),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: c.accent, foregroundColor: c.onAccent),
                onPressed: _purchasingId != null ? null : () => _buy(p),
                child: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Recharger'),
              ),
            ]),
          ),
        ));
      }
      items.add(Text('Le prix à payer est affiché par $_storeName au moment du paiement. Il inclut les frais bancaires.', style: TextStyle(color: c.textSecondary, fontSize: 12)));
    }
    return items;
  }

  Widget _history(AppColors c) {
    if (_transactions.isEmpty) {
      return Text('Aucun mouvement pour le moment.', style: TextStyle(color: c.textSecondary));
    }
    final df = DateFormat('dd/MM/yyyy');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Derniers mouvements', style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      for (final t in _transactions)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_kind(t['kind'] as String?), style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w600)),
                Text(
                  [
                    if (t['createdAt'] is num) df.format(DateTime.fromMillisecondsSinceEpoch((t['createdAt'] as num).toInt())),
                    if ('${t['description'] ?? ''}'.isNotEmpty) '${t['description']}',
                  ].join(' · '),
                  style: TextStyle(color: c.textSecondary, fontSize: 12),
                ),
              ]),
            ),
            Text(
              '${((t['amountXof'] as num?) ?? 0) >= 0 ? '+' : '−'}${_n.format(((t['amountXof'] as num?) ?? 0).abs())} FCFA',
              style: TextStyle(color: ((t['amountXof'] as num?) ?? 0) >= 0 ? c.primary : c.textPrimary, fontWeight: FontWeight.bold),
            ),
          ]),
        ),
    ]);
  }
}
