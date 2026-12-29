import 'package:afrotok/services/read_meter.dart';
import 'package:afrotok/pages/component/consoleWidget.dart';


import 'package:flutter/material.dart';
import '../../admin/admin_palette.dart';
import '../../../utils/tx_amount.dart';


import 'package:intl/intl.dart';


import 'package:afrotok/services/api/users_api.dart';
import 'package:afrotok/services/api/users_mapper.dart';

import 'package:iconsax/iconsax.dart';

import '../../../models/model_data.dart';




// ==================== TRANSACTIONS LIST PAGE AVEC PAGINATION FIRESTORE ====================

class TransactionsListPage extends StatefulWidget {
  const TransactionsListPage({Key? key}) : super(key: key);

  @override
  _TransactionsListPageState createState() => _TransactionsListPageState();
}

class _TransactionsListPageState extends State<TransactionsListPage> {
  DateTime? _startDate;
  DateTime? _endDate;
  String _selectedType = "TOUS";
  String? _selectedUserId;
  final TextEditingController _emailController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // Groupes accordion (mode TOUS)
  static const _txGroups = {
    // Un achat de pièces (carte, Mobile Money, Google Play, App Store) est une recharge : il va avec les dépôts, pas avec les dépenses.
    'Dépôts':      ['DEPOSIT', 'COIN_PURCHASE'],
    'Gains':       ['VIEW_CASHOUT', 'EARNING', 'COIN_EARNED', 'REWARD', 'GIFT_RECEIVED'],
    'Dépenses':    ['SPEND', 'COIN_SPEND', 'GIFT_SENT', 'GIFT', 'LIKE'],
    'Retraits':    ['WITHDRAWAL'],
    'Conversions': ['CONVERSION'],
    'Autres':      <String>[],
  };
  static const _txGroupColors = {
    'Dépôts':      Color(0xFF2196F3),
    'Gains':       Color(0xFF4CAF50),
    'Dépenses':    Color(0xFFF44336),
    'Retraits':    Color(0xFFFF9800),
    'Conversions': Color(0xFF9C27B0),
    'Autres':      Color(0xFF607D8B),
  };
  static const _txGroupIcons = {
    'Gains':       Icons.trending_up,
    'Dépenses':    Icons.shopping_cart,
    'Retraits':    Icons.arrow_upward,
    'Conversions': Icons.swap_horiz,
    'Autres':      Icons.help_outline,
  };
  final Map<String, bool> _txGroupExpanded = {};
  final Map<String, int> _txGroupCounts = {};   // vrais totaux Firestore
  final Map<String, int> _txGroupShownCount = {}; // items affichés par groupe (2 par défaut)
  // Transactions de chaque groupe, chargées depuis l'API avec le MÊME filtre de natures que son compteur (04/12/2026).
  // Avant : les groupes triaient la première page générale par ancien type (DEPOT…) alors que les compteurs utilisaient
  // les natures de l'API (DEPOSIT…) : « Dépôts » annonçait N transactions mais n'en montrait aucune.
  final Map<String, List<TransactionSolde>> _groupItems = {};
  final Map<String, String?> _groupCursor = {};
  final Map<String, bool> _groupHasMore = {};
  final Set<String> _groupLoading = {};

  /// Natures (en minuscules, comme dans l'API) rangées dans un groupe nommé ; le reste va dans « Autres ».
  static final Set<String> _knownKinds = {
    for (final e in _txGroups.entries) ...e.value.map((k) => k.toLowerCase()),
  };

  // Pagination Firestore
  final int _pageSize = 10;
  List<TransactionSolde> _transactions = [];
  String? _cursor;
  bool _hasMore = true;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _isInitialLoad = true;

  // Pour éviter les appels multiples
  bool _isFiltering = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _loadFirstPage();
    _loadGroupCounts();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.offset >= _scrollController.position.maxScrollExtent - 200 &&
        !_scrollController.position.outOfRange &&
        !_isLoadingMore &&
        _hasMore &&
        !_isFiltering &&
        _selectedType != "TOUS") {
      printVm("📜 Scroll en bas - Chargement de la page suivante...");
      _loadNextPage();
    }
  }

  /// Comptes réels Firestore par groupe (count aggregation)
  Future<void> _loadGroupCounts() async {
    try {
      int knownTotal = 0;
      final Map<String, int> counts = {};
      for (final entry in _txGroups.entries) {
        if (entry.key == 'Autres') continue;
        final types = entry.value;
        if (types.isEmpty) { counts[entry.key] = 0; continue; }
        final c = await UsersApi.adminTransactionsCount(userId: _selectedUserId, kinds: types);
        counts[entry.key] = c;
        knownTotal += c;
      }
      final total = await UsersApi.adminTransactionsCount(userId: _selectedUserId);
      counts['Autres'] = (total - knownTotal).clamp(0, 999999);
      if (mounted) setState(() => _txGroupCounts.addAll(counts));
    } catch (e) {
      printVm("❌ Erreur count groupes: $e");
    }
  }

  /// Charger la première page
  Future<void> _loadFirstPage() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _isInitialLoad = true;
      _transactions = [];
      _cursor = null;
      _hasMore = true;
      _txGroupShownCount.clear();
    });

    printVm("🚀 Chargement de la première page...");
    printVm("🔍 Filtres - Type: $_selectedType, StartDate: $_startDate, EndDate: $_endDate, UserId: $_selectedUserId");

    try {
      _transactions = await _fetchFiltered(null);

      printVm("📊 Transactions après filtre local: ${_transactions.length}");
      printVm("📊 hasMore: $_hasMore");

    } catch (e, stack) {
      printVm("❌ Erreur chargement première page: $e");
      printVm(stack);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isLoading = false;
        _isInitialLoad = false;
      });
    }
  }

  /// Charger la page suivante
  Future<void> _loadNextPage() async {
    if (_isLoadingMore || !_hasMore || _isFiltering) return;

    setState(() {
      _isLoadingMore = true;
    });

    printVm("🚀 Chargement de la page suivante...");

    try {
      _transactions.addAll(await _fetchFiltered(_cursor));

      printVm("📊 Total transactions: ${_transactions.length}");
      printVm("📊 hasMore: $_hasMore");

    } catch (e, stack) {
      printVm("❌ Erreur chargement page suivante: $e");
      printVm(stack);
    } finally {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  /// Natures envoyées au serveur pour le filtre de type (l'API accepte les anciens noms : DEPOT, GAIN, RETRAITADMIN…).
  List<String>? get _typeKinds => _selectedType == "TOUS" ? null : [_selectedType];

  /// Une page de la liste plate à partir de [cursor] (met à jour _cursor et _hasMore). Le filtre de date reste local :
  /// on enchaîne quelques pages tant qu'il ne garde pas assez de lignes, sinon la liste restait vide.
  Future<List<TransactionSolde>> _fetchFiltered(String? cursor) async {
    final out = <TransactionSolde>[];
    var next = cursor;
    var more = true;
    for (var i = 0; i < 8 && more && out.length < _pageSize; i++) {
      final page = await UsersApi.adminTransactions(userId: _selectedUserId, kinds: _typeKinds, cursor: next, limit: _pageSize);
      out.addAll(_applyLocalFilters(page.items));
      next = page.next;
      more = next != null;
    }
    _cursor = next;
    _hasMore = more;
    return out;
  }

  /// Page suivante d'un groupe (mode TOUS), avec les natures du groupe ; « Autres » = natures hors des groupes nommés.
  Future<void> _loadGroupPage(String group) async {
    if (_groupLoading.contains(group) || _groupHasMore[group] == false) return;
    setState(() => _groupLoading.add(group));
    try {
      final kinds = _txGroups[group] ?? const <String>[];
      final out = <TransactionSolde>[];
      var next = _groupCursor[group];
      var more = true;
      for (var i = 0; i < 8 && more && out.length < _pageSize; i++) {
        final page = await UsersApi.adminTransactions(
            userId: _selectedUserId, kinds: kinds.isEmpty ? null : kinds, cursor: next, limit: kinds.isEmpty ? 50 : _pageSize);
        final rows = kinds.isEmpty
            ? page.items.where((r) => !_knownKinds.contains('${r['kind'] ?? ''}'.toLowerCase())).toList()
            : page.items;
        out.addAll(_applyLocalFilters(rows));
        next = page.next;
        more = next != null;
      }
      _groupItems.putIfAbsent(group, () => []).addAll(out);
      _groupCursor[group] = next;
      _groupHasMore[group] = more;
    } catch (e) {
      printVm("❌ Erreur chargement du groupe $group : $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible de charger ces transactions. Réessayez."), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _groupLoading.remove(group));
    }
  }

  void _resetGroups() {
    _groupItems.clear();
    _groupCursor.clear();
    _groupHasMore.clear();
    _txGroupShownCount.clear();
    _txGroupCounts.clear();
  }

  /// Appliquer le filtre local de date (le type est filtré par le serveur)
  List<TransactionSolde> _applyLocalFilters(List<Map<String, dynamic>> rows) {
    final filtered = <TransactionSolde>[];

    for (var row in rows) {
      final transaction = transactionFromApi(row, '${row['user_id'] ?? ''}');

      // Filtre par date
      if (_startDate != null || _endDate != null) {
        if (transaction.createdAt == null) continue;
        final date = DateTime.fromMillisecondsSinceEpoch(transaction.createdAt!);

        if (_startDate != null && date.isBefore(_startDate!)) continue;
        if (_endDate != null && date.isAfter(_endDate!.add(const Duration(days: 1)))) continue;
      }

      filtered.add(transaction);
    }

    return filtered;
  }

  /// Appliquer tous les filtres (réinitialise la pagination)
  Future<void> _applyFilters() async {
    if (_isFiltering) return;

    setState(() {
      _isFiltering = true;
    });

    printVm("🔄 Application des filtres...");

    // Réinitialiser tout
    _transactions = [];
    _cursor = null;
    _hasMore = true;
    _isLoadingMore = false;

    _resetGroups();
    await _loadFirstPage();
    _loadGroupCounts();
    // Groupes déjà ouverts : rechargés avec les nouveaux filtres
    for (final g in _txGroupExpanded.entries.where((e) => e.value).map((e) => e.key).toList()) {
      _loadGroupPage(g);
    }

    setState(() {
      _isFiltering = false;
    });
  }

  /// Rechercher un utilisateur par email
  Future<void> _searchUserByEmail() async {
    if (_emailController.text.trim().isEmpty) {
      setState(() {
        _selectedUserId = null;
      });
      _applyFilters();
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final found = await UsersApi.adminUserByEmail(_emailController.text.trim());

      if (found != null) {
        final userId = '${found['id']}';
        final userData = userFromApi(found);

        setState(() {
          _selectedUserId = userId;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Utilisateur trouvé: ${userData.pseudo ?? userData.email}"),
            backgroundColor: Colors.green,
          ),
        );
        _applyFilters();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Aucun utilisateur trouvé avec cet email"),
            backgroundColor: Colors.red,
          ),
        );
        setState(() {
          _selectedUserId = null;
        });
      }
    } catch (e) {
      printVm("❌ Erreur recherche utilisateur: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDate(BuildContext context, bool isStart) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2100),
      locale: const Locale("fr", "FR"),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
      _applyFilters();
    }
  }

  void _resetFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedType = "TOUS";
      _selectedUserId = null;
      _emailController.clear();
    });
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    AdminPalette.of(context);
    return Scaffold(
      backgroundColor: AdminPalette.bg,
      appBar: AppBar(
        title: Text(
          "Transactions",
          style: TextStyle(color: AdminPalette.textP, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AdminPalette.bg,
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: DropdownButton<String>(
              value: _selectedType,
              dropdownColor: AdminPalette.card,
              icon: Icon(Icons.filter_list, color: AdminPalette.textP),
              underline: const SizedBox(),
              items: _getTypeDropdownItems(),
              onChanged: (val) {
                setState(() {
                  _selectedType = val!;
                });
                _applyFilters();
              },
            ),
          )
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche par email
          _buildSearchBar(),

          // Filtres par date
          _buildDateFilters(),

          // Indicateur de filtre utilisateur
          if (_selectedUserId != null) _buildUserFilterIndicator(),

          // Liste des transactions
          Expanded(
            child: _buildTransactionList(),
          ),
        ],
      ),
    );
  }

  List<DropdownMenuItem<String>> _getTypeDropdownItems() {
    final types = [
      "TOUS",
      "DEPOT",
      "DEPOTADMIN",
      "RETRAIT",
      "RETRAITADMIN",
      "GAIN",
      "GAIN_PIECES",
      "DEPENSE",
      "ACHAT_PIECES",
      "CONVERSION_PIECES",
      "CADEAU_PIECES",
      "CADEAU_PIECES_RECU",
      "LIKE_PIECES",
      "DEPENSE_PIECES",
      "REMBOURSEMENT",
    ];

    return types.map((type) {
      return DropdownMenuItem(
        value: type,
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _getTransactionColor(type == "TOUS" ? null : type),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              type == "TOUS" ? "TOUS" : _formatTransactionType(type),
              style: TextStyle(color: AdminPalette.textP, fontSize: 12),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AdminPalette.border,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _emailController,
              style: TextStyle(color: AdminPalette.textP, fontSize: 14),
              decoration: InputDecoration(
                hintText: "Rechercher par email...",
                hintStyle: TextStyle(color: AdminPalette.textS),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AdminPalette.border,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                suffixIcon: IconButton(
                  icon: Icon(Icons.clear, color: AdminPalette.textS, size: 20),
                  onPressed: () {
                    _emailController.clear();
                    setState(() {
                      _selectedUserId = null;
                    });
                    _applyFilters();
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.search, color: AdminPalette.gold),
            onPressed: _searchUserByEmail,
          ),
        ],
      ),
    );
  }

  Widget _buildDateFilters() {
    return Container(
      padding: const EdgeInsets.all(12),
      color: AdminPalette.card,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                _startDate == null
                    ? "Date début"
                    : DateFormat("dd/MM/yyyy").format(_startDate!),
                style: const TextStyle(fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade800,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => _selectDate(context, true),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 16),
              label: Text(
                _endDate == null
                    ? "Date fin"
                    : DateFormat("dd/MM/yyyy").format(_endDate!),
                style: const TextStyle(fontSize: 12),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade800,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onPressed: () => _selectDate(context, false),
            ),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade800,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            onPressed: _resetFilters,
            child: const Icon(Icons.clear, size: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildUserFilterIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.blue[900]!.withOpacity(0.3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Filtré par utilisateur ID: $_selectedUserId",
            style: TextStyle(color: AdminPalette.blue, fontSize: 12),
          ),
          IconButton(
            icon: Icon(Icons.close, size: 16, color: AdminPalette.blue),
            onPressed: () {
              setState(() {
                _selectedUserId = null;
                _emailController.clear();
              });
              _applyFilters();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList() {
    if (_isInitialLoad && _isLoading) {
      return Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AdminPalette.gold)));
    }

    if (_transactions.isEmpty && !_isLoading && !_isLoadingMore) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.search_off, color: AdminPalette.textS, size: 60),
          const SizedBox(height: 16),
          Text("Aucune transaction", style: TextStyle(color: AdminPalette.textS, fontSize: 16)),
          const SizedBox(height: 8),
          Text(
            _selectedUserId != null ? "Cet utilisateur n'a aucune transaction" : "Aucune transaction trouvée",
            style: TextStyle(color: AdminPalette.textS, fontSize: 12),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _resetFilters,
            style: ElevatedButton.styleFrom(backgroundColor: AdminPalette.gold, foregroundColor: Colors.black),
            child: const Text("Réinitialiser les filtres"),
          ),
        ]),
      );
    }

    // Mode groupé uniquement quand aucun filtre de type n'est actif
    if (_selectedType == "TOUS") {
      return _buildGroupedList();
    }

    // Mode liste plate (filtre de type actif)
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      itemCount: _transactions.length + (_hasMore && !_isFiltering ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _transactions.length) return _buildLoadingMoreIndicator();
        return _buildTransactionCard(_transactions[index]);
      },
    );
  }

  String _amountLabel(TransactionSolde t) {
    final base = TxAmount.storedInCoins(t)
        ? '${TxAmount.fmt(t.montant ?? 0)} pièces'
        : '${NumberFormat('#,##0.##', 'fr').format(t.montant ?? 0)} FCFA';
    // Achat de pièces : montant réellement payé, devise et moyen de paiement
    final paid = TxAmount.paidLabel(t);
    return paid == null ? base : '$base ($paid)';
  }

  static const _coinTypes = {
    'GAIN_PIECES', 'CADEAU_PIECES', 'CADEAU_PIECES_RECU', 'LIKE_PIECES', 'DEPENSE_PIECES',
  };

  Widget _buildGroupedList() {
    // Ordre fixe des groupes (Dépôts, Gains, Dépenses, Retraits, Conversions, Autres)
    final sortedGroups = _txGroups.keys.toList();

    return ListView(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      children: [
        ...sortedGroups.map((group) {
          final allLoaded = _groupItems[group] ?? const <TransactionSolde>[];
          final groupLoading = _groupLoading.contains(group);
          final groupHasMore = _groupHasMore[group] ?? true;

          // Compte réel Firestore (si disponible), sinon fallback sur chargé
          final realCount = _txGroupCounts[group] ?? allLoaded.length;
          if (realCount == 0 && allLoaded.isEmpty) return const SizedBox.shrink();

          final isOpen = _txGroupExpanded[group] ?? false;
          final groupColor = _txGroupColors[group] ?? AdminPalette.textS;
          final shown = _txGroupShownCount[group] ?? 2;
          final visibleItems = allLoaded.take(shown).toList();
          final hasMoreLoaded = allLoaded.length > shown;
          final hasMoreInFirestore = groupHasMore && realCount > allLoaded.length;
          final remaining = (_txGroupCounts.containsKey(group) ? realCount : allLoaded.length) - visibleItems.length;

          // Calcul des totaux (sur items chargés)
          double totalFcfa = 0;
          int totalCoins = 0;
          for (final tx in allLoaded) {
            final t = tx.type?.toUpperCase() ?? '';
            if (_coinTypes.contains(t) || TxAmount.storedInCoins(tx)) {
              totalCoins += (tx.montant?.toInt() ?? 0);
            } else {
              totalFcfa += (tx.montant ?? 0);
            }
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── En-tête groupe ──
              GestureDetector(
                onTap: () {
                  setState(() => _txGroupExpanded[group] = !isOpen);
                  if (!isOpen && !_groupItems.containsKey(group)) _loadGroupPage(group);
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: groupColor.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: groupColor.withOpacity(0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(_txGroupIcons[group], color: groupColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(group,
                                style: TextStyle(color: groupColor, fontWeight: FontWeight.bold,
                                    fontSize: 14, letterSpacing: 0.5)),
                          ),
                          // Vrai total Firestore
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                            decoration: BoxDecoration(
                              color: groupColor.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: _txGroupCounts.containsKey(group)
                                ? Text('$realCount',
                                    style: TextStyle(color: groupColor, fontWeight: FontWeight.w800, fontSize: 12))
                                : SizedBox(
                                    width: 12, height: 12,
                                    child: CircularProgressIndicator(strokeWidth: 1.5, color: groupColor)),
                          ),
                          const SizedBox(width: 6),
                          Icon(isOpen ? Icons.expand_less : Icons.expand_more, color: groupColor, size: 20),
                        ],
                      ),
                      // ── Stats totaux ──
                      if (allLoaded.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (totalFcfa > 0)
                              _StatChip(label: 'Total FCFA', value: '${totalFcfa.toStringAsFixed(2)} FCFA', color: groupColor),
                            if (totalCoins > 0)
                              _StatChip(label: 'Total pièces', value: '$totalCoins 🪙', color: groupColor),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              // ── Items (2 par défaut, +5 à chaque "Voir plus") ──
              if (isOpen) ...[
                ...visibleItems.map((tx) => _buildTransactionCard(tx)),
                if (groupLoading)
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: groupColor))),
                  )
                else if (allLoaded.isEmpty && !groupHasMore)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                    child: Text("Aucune transaction pour ces filtres", style: TextStyle(color: AdminPalette.textS, fontSize: 12)),
                  )
                else if (hasMoreLoaded || hasMoreInFirestore)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: TextButton(
                      onPressed: () {
                        setState(() => _txGroupShownCount[group] = shown + 5);
                        // Pas assez de lignes chargées pour ce groupe : page suivante depuis l'API
                        if (allLoaded.length < shown + 5 && groupHasMore) _loadGroupPage(group);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: groupColor,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        remaining > 0 ? '+ Voir plus ($remaining restantes)' : '+ Voir plus',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 4),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildLoadingMoreIndicator() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: _isLoadingMore
            ? CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(AdminPalette.gold),
        )
            : const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildTransactionCard(TransactionSolde transaction) {
    final color = _getTransactionColor(transaction.type);
    final icon = _getTransactionIcon(transaction.type);
    final typeText = _formatTransactionType(transaction.type);
    final isDepot = transaction.type == 'DEPOT' || transaction.type == 'DEPOTADMIN';
    final isGain = transaction.type == 'GAIN' || transaction.type == 'GAIN_PIECES';

    // Unité réelle du montant (pièces ou FCFA), y compris les achats payés en pièces
    final String amountDisplay = _amountLabel(transaction);

    // Un achat de pièces ajoute des pièces au solde : « + »
    final isCredit = isDepot || isGain || transaction.type == 'ACHAT_PIECES';
    final prefix = isCredit ? "+ " : "- ";

    return Card(
      color: AdminPalette.card,
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 2,
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            shape: BoxShape.circle,
            border: Border.all(color: color),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                '$prefix$amountDisplay',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isCredit ? Colors.green : Colors.orange,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color),
              ),
              child: Text(
                typeText,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (transaction.description != null && transaction.description!.isNotEmpty)
              Text(
                transaction.description!,
                style: TextStyle(
                  color: AdminPalette.textS,
                  fontSize: 12,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            const SizedBox(height: 4),
            Text(
              _formatDate(transaction.createdAt ?? 0),
              style: TextStyle(
                color: AdminPalette.textS,
                fontSize: 11,
              ),
            ),
          ],
        ),
        trailing: Icon(
          Icons.arrow_forward_ios,
          color: AdminPalette.textS,
          size: 16,
        ),
        onTap: () => _showTransactionDetails(transaction),
      ),
    );
  }

  Future<void> _showTransactionDetails(TransactionSolde transaction) async {
    UserData? userData;
    if (transaction.user_id != null && transaction.user_id!.isNotEmpty) {
      try {
        userData = userFromApi(await UsersApi.publicProfile(transaction.user_id!));
      } catch (e) {
        printVm("❌ Erreur chargement utilisateur: $e");
      }
    }

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => AlertDialog(
        backgroundColor: AdminPalette.card,
        title: Row(
          children: [
            Icon(Icons.receipt_long, color: AdminPalette.gold),
            const SizedBox(width: 8),
            Text(
              "Détails de la transaction",
              style: TextStyle(color: AdminPalette.textP, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (userData != null) ...[
                _buildDetailItem("Utilisateur", "${userData.pseudo ?? 'N/A'} (${userData.email ?? 'N/A'})"),
                _buildDetailItem("Téléphone", userData.numeroDeTelephone ?? 'N/A'),
                const SizedBox(height: 16),
              ],
              _buildDetailItem("Type", _formatTransactionType(transaction.type)),
              _buildDetailItem("Montant", _amountLabel(transaction)),
              if (transaction.netEstimate != null)
                _buildDetailItem(transaction.paymentMethod == 'Carte bancaire' ? 'Net estimé (après les frais FeexPay)' : "Net estimé (après la part ${transaction.paymentMethod == 'Google Play' ? 'de Google' : "d'Apple"})",
                    '${NumberFormat('#,##0.00', 'fr').format(transaction.netEstimate)} ${transaction.currency ?? ''}'),
              if ((transaction.beneficiaryPseudo ?? '').isNotEmpty)
                _buildDetailItem("Bénéficiaire", '@${transaction.beneficiaryPseudo}'),
              if (transaction.frais != null && transaction.frais! > 0)
                _buildDetailItem("Frais", "${transaction.frais?.toStringAsFixed(2) ?? '0.00'} FCFA"),
              if (transaction.description != null && transaction.description!.isNotEmpty)
                _buildDetailItem("Description", transaction.description!),
              if (transaction.statut != null && transaction.statut!.isNotEmpty)
                _buildDetailItem("Statut", transaction.statut!),
              if (transaction.methode_paiement != null && transaction.methode_paiement!.isNotEmpty)
                _buildDetailItem("Méthode", transaction.methode_paiement!),
              _buildDetailItem("Date", _formatDetailedDate(transaction.createdAt ?? 0)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              "Fermer",
              style: TextStyle(color: AdminPalette.gold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(
              "$label:",
              style: TextStyle(
                color: AdminPalette.textS,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                color: AdminPalette.textP,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ==================== MÉTHODES UTILITAIRES ====================

  Color _getTransactionColor(String? type) {
    switch (type?.toUpperCase()) {
      case 'DEPOT':
      case 'DEPOTADMIN':
        return Colors.green;
      case 'RETRAIT':
      case 'RETRAITADMIN':
        return Colors.orange;
      case 'GAIN':
      case 'GAIN_PIECES':
        return Colors.blue;
      case 'DEPENSE':
      case 'ACHAT_PIECES':
      case 'CADEAU_PIECES':
      case 'DEPENSE_PIECES':
        return Colors.red;
      case 'LIKE_PIECES':
        return Colors.blue;
      case 'CONVERSION_PIECES':
        return Colors.purple;
      case 'CADEAU_PIECES_RECU':
        return Colors.pink;
      default:
        return AdminPalette.textS;
    }
  }

  IconData _getTransactionIcon(String? type) {
    switch (type?.toUpperCase()) {
      case 'DEPOT':
      case 'DEPOTADMIN':
        return Iconsax.arrow_down;
      case 'RETRAIT':
      case 'RETRAITADMIN':
        return Iconsax.arrow_up;
      case 'GAIN':
      case 'GAIN_PIECES':
        return Iconsax.gift;
      case 'DEPENSE':
        return Iconsax.wallet_minus;
      case 'ACHAT_PIECES':
        return Iconsax.shopping_bag;
      case 'CONVERSION_PIECES':
        return Iconsax.convert_card;
      case 'CADEAU_PIECES':
      case 'CADEAU_PIECES_RECU':
        return Iconsax.gift;
      case 'LIKE_PIECES':
        return Iconsax.heart;
      default:
        return Iconsax.transaction_minus;
    }
  }

  String _formatTransactionType(String? type) {
    switch (type?.toUpperCase()) {
      case 'DEPOTADMIN':
        return 'Dépôt Admin';
      case 'RETRAITADMIN':
        return 'Retrait Admin';
      case 'DEPOT':
        return 'Dépôt';
      case 'RETRAIT':
        return 'Retrait';
      case 'GAIN':
        return 'Gain';
      case 'GAIN_PIECES':
        return 'Gain en pièces';
      case 'DEPENSE':
        return 'Dépense';
      case 'ACHAT_PIECES':
        return 'Achat pièces';
      case 'CONVERSION_PIECES':
        return 'Conversion';
      case 'CADEAU_PIECES':
        return 'Cadeau envoyé';
      case 'CADEAU_PIECES_RECU':
        return 'Cadeau reçu';
      case 'LIKE_PIECES':
        return 'Like → Pièces';
      case 'DEPENSE_PIECES':
        return 'Dépense pièces';
      case 'REMBOURSEMENT':
        return 'Remboursement';
      default:
        return type ?? 'Inconnu';
    }
  }

  String _formatDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (date.isAfter(today)) {
      return 'Aujourd\'hui à ${DateFormat('HH:mm').format(date)}';
    } else if (date.isAfter(yesterday)) {
      return 'Hier à ${DateFormat('HH:mm').format(date)}';
    } else {
      return DateFormat('dd/MM/yyyy à HH:mm').format(date);
    }
  }

  String _formatDetailedDate(int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateFormat('dd/MM/yyyy à HH:mm:ss').format(date);
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: color.withOpacity(0.75), fontSize: 11),
            ),
            TextSpan(
              text: value,
              style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}

// class TransactionsListPage extends StatefulWidget {
//   const TransactionsListPage({Key? key}) : super(key: key);
//
//   @override
//   _TransactionsListPageState createState() => _TransactionsListPageState();
// }
//
// class _TransactionsListPageState extends State<TransactionsListPage> {
//   DateTime? _startDate;
//   DateTime? _endDate;
//   String _selectedType = "TOUS";
//   String? _selectedUserEmail;
//   final TextEditingController _emailController = TextEditingController();
//   final ScrollController _scrollController = ScrollController();
//
//   // Pagination
//   int _currentPage = 0;
//   final int _pageSize = 10;
//   List<TransactionSolde> _allTransactions = [];
//   List<TransactionSolde> _displayedTransactions = [];
//   bool _isLoadingMore = false;
//   bool _hasMoreData = true;
//   bool _isInitialLoad = true;
//
//   @override
//   void initState() {
//     super.initState();
//     _scrollController.addListener(_scrollListener);
//     // Charger les données initiales
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       _applyFilters();
//     });
//   }
//
//   @override
//   void dispose() {
//     _scrollController.dispose();
//     _emailController.dispose();
//     super.dispose();
//   }
//
//   void _scrollListener() {
//     if (_scrollController.offset >=
//         _scrollController.position.maxScrollExtent - 100 &&
//         !_scrollController.position.outOfRange &&
//         !_isLoadingMore &&
//         _hasMoreData) {
//       _loadMoreTransactions();
//     }
//   }
//
//   Future<void> _loadMoreTransactions() async {
//     if (_isLoadingMore) return;
//
//     setState(() {
//       _isLoadingMore = true;
//     });
//
//     await Future.delayed(Duration(milliseconds: 500));
//
//     final nextPage = _currentPage + 1;
//     final startIndex = nextPage * _pageSize;
//
//     if (startIndex >= _allTransactions.length) {
//       setState(() {
//         _hasMoreData = false;
//         _isLoadingMore = false;
//       });
//       return;
//     }
//
//     final endIndex = (startIndex + _pageSize).clamp(0, _allTransactions.length);
//     final newTransactions = _allTransactions.sublist(startIndex, endIndex);
//
//     setState(() {
//       _displayedTransactions.addAll(newTransactions);
//       _currentPage = nextPage;
//       _isLoadingMore = false;
//       _hasMoreData = endIndex < _allTransactions.length;
//     });
//   }
//
//   Future<void> _selectDate(BuildContext context, bool isStart) async {
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: DateTime.now(),
//       firstDate: DateTime(2023),
//       lastDate: DateTime(2100),
//       locale: const Locale("fr", "FR"),
//     );
//     if (picked != null) {
//       setState(() {
//         if (isStart) {
//           _startDate = picked;
//         } else {
//           _endDate = picked;
//         }
//       });
//       _applyFilters();
//     }
//   }
//
//   Future<void> _searchUserByEmail() async {
//     if (_emailController.text.isEmpty) {
//       setState(() {
//         _selectedUserEmail = null;
//       });
//       _applyFilters();
//       return;
//     }
//
//     // Rechercher l'utilisateur par email
//     final userQuery = await FirebaseFirestore.instance
//         .collection("Users")
//         .where("email", isEqualTo: _emailController.text.trim())
//         .limit(1)
//         .getM('adminprofil.dart:1277');
//
//     if (userQuery.docs.isNotEmpty) {
//       final userData = UserData.fromJson(userQuery.docs.first.data());
//       setState(() {
//         _selectedUserEmail = userData.email;
//       });
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Utilisateur trouvé: ${userData.pseudo ?? userData.email}"),
//           backgroundColor: Colors.green,
//         ),
//       );
//       _applyFilters();
//     } else {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text("Aucun utilisateur trouvé avec cet email"),
//           backgroundColor: Colors.red,
//         ),
//       );
//       setState(() {
//         _selectedUserEmail = null;
//       });
//       _applyFilters();
//     }
//   }
//
//   void _applyFilters() {
//     setState(() {
//       _currentPage = 0;
//       _displayedTransactions = [];
//       _hasMoreData = true;
//       _isInitialLoad = true;
//     });
//   }
//
//   // Stream pour récupérer les transactions avec filtres
//   Stream<List<TransactionSolde>> get _transactionsStream {
//     Query query = FirebaseFirestore.instance
//         .collection("TransactionSoldes")
//         .orderBy("createdAt", descending: true);
//
//     // Si un email utilisateur est sélectionné, on filtre par user_id
//     if (_selectedUserEmail != null && _selectedUserEmail!.isNotEmpty) {
//       // On retourne un stream vide temporairement, le vrai filtre se fera après
//       return Stream.value([]);
//     }
//
//     return query.snapshotsM('adminprofil.dart:1326').map((snapshot) {
//       List<TransactionSolde> transactions = snapshot.docs.map((e) {
//         final data = e.data() as Map<String, dynamic>;
//         data['id'] = e.id;
//         return TransactionSolde.fromJson(data);
//       }).toList();
//
//       // Appliquer les filtres locaux (date et type)
//       return transactions.where((t) {
//         if (t.createdAt == null) return false;
//         final date = DateTime.fromMillisecondsSinceEpoch(t.createdAt!);
//
//         // Filtrage par date
//         if (_startDate != null && date.isBefore(_startDate!)) {
//           return false;
//         }
//         if (_endDate != null && date.isAfter(_endDate!.add(const Duration(days: 1)))) {
//           return false;
//         }
//
//         // Filtrage par type
//         if (_selectedType != "TOUS" && t.type?.toUpperCase() != _selectedType) {
//           return false;
//         }
//
//         return true;
//       }).toList();
//     });
//   }
//
//   // Stream pour récupérer les transactions d'un utilisateur spécifique
//   Stream<List<TransactionSolde>> get _userTransactionsStream {
//     if (_selectedUserEmail == null || _selectedUserEmail!.isEmpty) {
//       return Stream.value([]);
//     }
//
//     // D'abord récupérer l'ID utilisateur à partir de l'email
//     return FirebaseFirestore.instance
//         .collection("Users")
//         .where("email", isEqualTo: _selectedUserEmail)
//         .limit(1)
//         .snapshotsM('adminprofil.dart:1367')
//         .asyncMap((userSnapshot) async {
//       if (userSnapshot.docs.isEmpty) return [];
//
//       final userId = userSnapshot.docs.first.id;
//
//       // Maintenant récupérer les transactions de cet utilisateur
//       final transactionsSnapshot = await FirebaseFirestore.instance
//           .collection("TransactionSoldes")
//           .where("user_id", isEqualTo: userId)
//           .orderBy("createdAt", descending: true)
//           .getM('adminprofil.dart:1378');
//
//       List<TransactionSolde> transactions = transactionsSnapshot.docs.map((e) {
//         final data = e.data() as Map<String, dynamic>;
//         data['id'] = e.id;
//         return TransactionSolde.fromJson(data);
//       }).toList();
//
//       // Appliquer les filtres locaux (date et type)
//       return transactions.where((t) {
//         if (t.createdAt == null) return false;
//         final date = DateTime.fromMillisecondsSinceEpoch(t.createdAt!);
//
//         // Filtrage par date
//         if (_startDate != null && date.isBefore(_startDate!)) {
//           return false;
//         }
//         if (_endDate != null && date.isAfter(_endDate!.add(const Duration(days: 1)))) {
//           return false;
//         }
//
//         // Filtrage par type
//         if (_selectedType != "TOUS" && t.type?.toUpperCase() != _selectedType) {
//           return false;
//         }
//
//         return true;
//       }).toList();
//     });
//   }
//
//   // Méthode principale pour obtenir le stream selon le filtre
//   Stream<List<TransactionSolde>> get _filteredTransactionsStream {
//     if (_selectedUserEmail != null && _selectedUserEmail!.isNotEmpty) {
//       return _userTransactionsStream;
//     } else {
//       return _transactionsStream;
//     }
//   }
//
//   Future<void> _showTransactionDetails(TransactionSolde transaction) async {
//     // Récupérer les données utilisateur
//     UserData? userData;
//     if (transaction.user_id != null && transaction.user_id!.isNotEmpty) {
//       final userDoc = await FirebaseFirestore.instance
//           .collection("Users")
//           .doc(transaction.user_id)
//           .getM('adminprofil.dart:1425');
//
//       if (userDoc.exists) {
//         userData = UserData.fromJson(userDoc.data()!);
//       }
//     }
//
//     showDialog(
//       context: context,
//       barrierDismissible: true,
//       builder: (context) => AlertDialog(
//         backgroundColor: Colors.grey[900],
//         title: Row(
//           children: [
//             Icon(Icons.receipt_long, color: Colors.yellow[700]),
//             SizedBox(width: 8),
//             Text(
//               "Détails de la tran",
//               style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//             ),
//           ],
//         ),
//         content: SingleChildScrollView(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             mainAxisSize: MainAxisSize.min,
//             children: [
//               // Informations utilisateur
//               if (userData != null) ...[
//                 _buildDetailItem("Utilisateur",
//                     "${userData.pseudo ?? 'N/A'} (${userData.email ?? 'N/A'})"),
//                 _buildDetailItem("Téléphone", userData.numeroDeTelephone ?? 'N/A'),
//                 SizedBox(height: 16),
//               ],
//
//               // Informations transaction
//               _buildDetailItem("Type", _formatTransactionType(transaction.type)),
//               _buildDetailItem("Montant", "${transaction.montant?.toStringAsFixed(2) ?? '0.00'} FCFA"),
//
//               if (transaction.frais != null && transaction.frais! > 0)
//                 _buildDetailItem("Frais", "${transaction.frais?.toStringAsFixed(2) ?? '0.00'} FCFA"),
//
//               if (transaction.montant_total != null && transaction.montant_total! > 0)
//                 _buildDetailItem("Montant total", "${transaction.montant_total?.toStringAsFixed(2) ?? '0.00'} FCFA"),
//
//               if (transaction.description != null && transaction.description!.isNotEmpty)
//                 _buildDetailItem("Description", transaction.description!),
//
//               if (transaction.statut != null && transaction.statut!.isNotEmpty)
//                 _buildDetailItem("Statut", transaction.statut!),
//
//               if (transaction.methode_paiement != null && transaction.methode_paiement!.isNotEmpty)
//                 _buildDetailItem("Méthode de paiement", transaction.methode_paiement!),
//
//               if (transaction.id_transaction_cinetpay != null && transaction.id_transaction_cinetpay!.isNotEmpty)
//                 _buildDetailItem("ID CinetPay", transaction.id_transaction_cinetpay!),
//
//               _buildDetailItem("Date", _formatDetailedDate(transaction.createdAt ?? 0)),
//             ],
//           ),
//         ),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.of(context).pop(),
//             child: Text(
//               "Fermer",
//               style: TextStyle(color: Colors.yellow[700]),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildDetailItem(String label, String value) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4),
//       child: Row(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Expanded(
//             flex: 2,
//             child: Text(
//               "$label:",
//               style: TextStyle(
//                 color: Colors.grey[400],
//                 fontWeight: FontWeight.bold,
//                 fontSize: 12,
//               ),
//             ),
//           ),
//           Expanded(
//             flex: 3,
//             child: Text(
//               value,
//               style: TextStyle(
//                 color: Colors.white,
//                 fontSize: 12,
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   String _formatDetailedDate(int timestamp) {
//     final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
//     return DateFormat('dd/MM/yyyy à HH:mm:ss').format(date);
//   }
//
//   // Liste mise à jour avec les nouveaux types
//   final List<String> _types = [
//     "TOUS",
//     "DEPOT",
//     "RETRAIT",
//     "DEPOTADMIN",
//     "RETRAITADMIN",
//     "GAIN",
//     "DEPENSE",
//   ];
//
//   // Méthode pour obtenir la couleur selon le type de transaction
//   Color _getTransactionColor(String? type) {
//     switch (type?.toUpperCase()) {
//       case 'DEPOT':
//       case 'DEPOTADMIN':
//         return Colors.green;
//       case 'RETRAIT':
//       case 'RETRAITADMIN':
//         return Colors.orange;
//       case 'GAIN':
//         return Colors.blue;
//       case 'DEPENSE':
//         return Colors.red;
//       default:
//         return Colors.grey;
//     }
//   }
//
//   // Méthode pour obtenir l'icône selon le type de transaction
//   IconData _getTransactionIcon(String? type) {
//     switch (type?.toUpperCase()) {
//       case 'DEPOT':
//       case 'DEPOTADMIN':
//         return Iconsax.arrow_down;
//       case 'RETRAIT':
//       case 'RETRAITADMIN':
//         return Iconsax.arrow_up;
//       case 'GAIN':
//         return Iconsax.gift;
//       case 'DEPENSE':
//         return Iconsax.wallet_minus;
//       default:
//         return Iconsax.transaction_minus;
//     }
//   }
//
//   // Méthode pour formater le type de transaction
//   String _formatTransactionType(String? type) {
//     switch (type?.toUpperCase()) {
//       case 'DEPOTADMIN':
//         return 'Dépôt Admin';
//       case 'RETRAITADMIN':
//         return 'Retrait Admin';
//       case 'DEPOT':
//         return 'Dépôt';
//       case 'RETRAIT':
//         return 'Retrait';
//       case 'GAIN':
//         return 'Gain';
//       case 'DEPENSE':
//         return 'Dépense';
//       default:
//         return type ?? 'Inconnu';
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFF0A0A0A),
//       appBar: AppBar(
//         title: const Text(
//           "Transactions",
//           style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
//         ),
//         backgroundColor: Colors.black,
//         centerTitle: true,
//         actions: [
//           // Filtre par type
//           Padding(
//             padding: const EdgeInsets.symmetric(horizontal: 8),
//             child: DropdownButton<String>(
//               value: _selectedType,
//               dropdownColor: Colors.black87,
//               icon: const Icon(Icons.filter_list, color: Colors.white),
//               underline: const SizedBox(),
//               items: _types
//                   .map((type) => DropdownMenuItem(
//                 value: type,
//                 child: Row(
//                   children: [
//                     Container(
//                       width: 8,
//                       height: 8,
//                       decoration: BoxDecoration(
//                         color: _getTransactionColor(type == "TOUS" ? null : type),
//                         shape: BoxShape.circle,
//                       ),
//                     ),
//                     SizedBox(width: 8),
//                     Text(
//                       type == "TOUS" ? "TOUS" : _formatTransactionType(type),
//                       style: TextStyle(
//                         color: Colors.white,
//                         fontSize: 12,
//                       ),
//                     ),
//                   ],
//                 ),
//               ))
//                   .toList(),
//               onChanged: (val) {
//                 setState(() {
//                   _selectedType = val!;
//                 });
//                 _applyFilters();
//               },
//             ),
//           )
//         ],
//       ),
//       body: Column(
//         children: [
//           // Barre de recherche par email
//           Container(
//             padding: const EdgeInsets.all(12),
//             color: Colors.grey[800],
//             child: Row(
//               children: [
//                 Expanded(
//                   child: TextField(
//                     controller: _emailController,
//                     style: TextStyle(color: Colors.white, fontSize: 14),
//                     decoration: InputDecoration(
//                       hintText: "Rechercher par email...",
//                       hintStyle: TextStyle(color: Colors.grey[400]),
//                       border: OutlineInputBorder(
//                         borderRadius: BorderRadius.circular(8),
//                         borderSide: BorderSide.none,
//                       ),
//                       filled: true,
//                       fillColor: Colors.grey[700],
//                       contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//                       suffixIcon: IconButton(
//                         icon: Icon(Icons.clear, color: Colors.grey[400], size: 20),
//                         onPressed: () {
//                           _emailController.clear();
//                           setState(() {
//                             _selectedUserEmail = null;
//                           });
//                           _applyFilters();
//                         },
//                       ),
//                     ),
//                   ),
//                 ),
//                 SizedBox(width: 8),
//                 IconButton(
//                   icon: Icon(Icons.search, color: Colors.yellow[700]),
//                   onPressed: _searchUserByEmail,
//                 ),
//               ],
//             ),
//           ),
//
//           // Filtres par date
//           Container(
//             padding: const EdgeInsets.all(12),
//             color: Colors.grey[900],
//             child: Row(
//               mainAxisAlignment: MainAxisAlignment.spaceAround,
//               children: [
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     icon: Icon(Icons.calendar_today, size: 16),
//                     label: Text(
//                       _startDate == null
//                           ? "Date début"
//                           : DateFormat("dd/MM/yyyy").format(_startDate!),
//                       style: TextStyle(fontSize: 12),
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.green.shade800,
//                       foregroundColor: Colors.white,
//                       padding: EdgeInsets.symmetric(vertical: 12),
//                     ),
//                     onPressed: () => _selectDate(context, true),
//                   ),
//                 ),
//                 SizedBox(width: 12),
//                 Expanded(
//                   child: ElevatedButton.icon(
//                     icon: Icon(Icons.calendar_today, size: 16),
//                     label: Text(
//                       _endDate == null
//                           ? "Date fin"
//                           : DateFormat("dd/MM/yyyy").format(_endDate!),
//                       style: TextStyle(fontSize: 12),
//                     ),
//                     style: ElevatedButton.styleFrom(
//                       backgroundColor: Colors.blue.shade800,
//                       foregroundColor: Colors.white,
//                       padding: EdgeInsets.symmetric(vertical: 12),
//                     ),
//                     onPressed: () => _selectDate(context, false),
//                   ),
//                 ),
//                 SizedBox(width: 12),
//                 ElevatedButton(
//                   style: ElevatedButton.styleFrom(
//                     backgroundColor: Colors.red.shade800,
//                     foregroundColor: Colors.white,
//                     padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//                   ),
//                   onPressed: () {
//                     setState(() {
//                       _startDate = null;
//                       _endDate = null;
//                       _selectedUserEmail = null;
//                       _emailController.clear();
//                       _selectedType = "TOUS";
//                     });
//                     _applyFilters();
//                   },
//                   child: Icon(Icons.clear, size: 16),
//                 ),
//               ],
//             ),
//           ),
//
//           // Indicateur de filtre utilisateur
//           if (_selectedUserEmail != null)
//             Container(
//               padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               color: Colors.blue[900]!.withOpacity(0.3),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     "Filtré par: $_selectedUserEmail",
//                     style: TextStyle(color: Colors.blue[200], fontSize: 12),
//                   ),
//                   IconButton(
//                     icon: Icon(Icons.close, size: 16, color: Colors.blue[200]),
//                     onPressed: () {
//                       setState(() {
//                         _selectedUserEmail = null;
//                         _emailController.clear();
//                       });
//                       _applyFilters();
//                     },
//                   ),
//                 ],
//               ),
//             ),
//
//           // Statistiques rapides
//           _buildQuickStats(),
//
//           // Liste des transactions
//           Expanded(
//             child: StreamBuilder<List<TransactionSolde>>(
//               stream: _filteredTransactionsStream,
//               builder: (context, snapshot) {
//                 if (snapshot.connectionState == ConnectionState.waiting && _isInitialLoad) {
//                   return Center(
//                     child: CircularProgressIndicator(
//                       valueColor: AlwaysStoppedAnimation<Color>(Colors.yellow[700]!),
//                     ),
//                   );
//                 }
//
//                 if (snapshot.hasError) {
//                   return Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.error_outline, color: Colors.red, size: 50),
//                         SizedBox(height: 16),
//                         Text(
//                           "Erreur de chargement",
//                           style: TextStyle(color: Colors.red, fontSize: 16),
//                         ),
//                         SizedBox(height: 8),
//                         Text(
//                           "Veuillez réessayer",
//                           style: TextStyle(color: Colors.grey, fontSize: 14),
//                         ),
//                       ],
//                     ),
//                   );
//                 }
//
//                 if (!snapshot.hasData || snapshot.data!.isEmpty) {
//                   return Center(
//                     child: Column(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.search_off, color: Colors.grey, size: 60),
//                         SizedBox(height: 16),
//                         Text(
//                           "Aucune transaction",
//                           style: TextStyle(color: Colors.grey, fontSize: 16),
//                         ),
//                         SizedBox(height: 8),
//                         Text(
//                           _selectedUserEmail != null
//                               ? "Cet utilisateur n'a aucune transaction"
//                               : "Aucune transaction trouvée",
//                           style: TextStyle(color: Colors.grey, fontSize: 12),
//                         ),
//                         SizedBox(height: 16),
//                         ElevatedButton(
//                           onPressed: () {
//                             setState(() {
//                               _startDate = null;
//                               _endDate = null;
//                               _selectedType = "TOUS";
//                               _selectedUserEmail = null;
//                               _emailController.clear();
//                             });
//                             _applyFilters();
//                           },
//                           style: ElevatedButton.styleFrom(
//                             backgroundColor: Colors.yellow[700],
//                             foregroundColor: Colors.black,
//                           ),
//                           child: Text("Réinitialiser les filtres"),
//                         ),
//                       ],
//                     ),
//                   );
//                 }
//
//                 final filtered = snapshot.data!;
//
//                 // Mettre à jour les données seulement si nécessaire
//                 if (_allTransactions != filtered) {
//                   _allTransactions = filtered;
//                   _currentPage = 0;
//                   _displayedTransactions = [];
//                   _hasMoreData = filtered.length > _pageSize;
//
//                   // Charger la première page
//                   final endIndex = _pageSize.clamp(0, filtered.length);
//                   _displayedTransactions = filtered.sublist(0, endIndex);
//                   _isInitialLoad = false;
//                 }
//
//                 return Column(
//                   children: [
//                     // Compteur de résultats
//                     Container(
//                       padding: EdgeInsets.all(8),
//                       color: Colors.grey[800],
//                       child: Row(
//                         mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                         children: [
//                           Text(
//                             "Affichées: ${_displayedTransactions.length}",
//                             style: TextStyle(color: Colors.grey[400], fontSize: 12),
//                           ),
//                           Text(
//                             "Total: ${_allTransactions.length}",
//                             style: TextStyle(color: Colors.grey[400], fontSize: 12),
//                           ),
//                         ],
//                       ),
//                     ),
//
//                     Expanded(
//                       child: ListView.builder(
//                         controller: _scrollController,
//                         padding: const EdgeInsets.all(12),
//                         itemCount: _displayedTransactions.length + (_isLoadingMore ? 1 : 0),
//                         itemBuilder: (context, index) {
//                           if (index == _displayedTransactions.length) {
//                             return _buildLoadingIndicator();
//                           }
//                           final t = _displayedTransactions[index];
//                           return _buildTransactionCard(t);
//                         },
//                       ),
//                     ),
//                   ],
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildLoadingIndicator() {
//     return Padding(
//       padding: const EdgeInsets.all(16),
//       child: Center(
//         child: CircularProgressIndicator(
//           valueColor: AlwaysStoppedAnimation<Color>(Colors.yellow[700]!),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildQuickStats() {
//     return StreamBuilder<QuerySnapshot>(
//       stream: FirebaseFirestore.instance
//           .collection("TransactionSoldes")
//           .snapshotsM('adminprofil.dart:1946'),
//       builder: (context, snapshot) {
//         if (!snapshot.hasData) {
//           return SizedBox.shrink();
//         }
//
//         final transactions = snapshot.data!.docs
//             .map((e) => TransactionSolde.fromJson(e.data() as Map<String, dynamic>))
//             .toList();
//
//         // Calcul des statistiques
//         final totalDepots = transactions
//             .where((t) => t.type == 'DEPOT' || t.type == 'DEPOTADMIN')
//             .fold(0.0, (sum, t) => sum + (t.montant ?? 0));
//
//         final totalRetraits = transactions
//             .where((t) => t.type == 'RETRAIT' || t.type == 'RETRAITADMIN')
//             .fold(0.0, (sum, t) => sum + (t.montant ?? 0));
//
//         final totalAdmin = transactions
//             .where((t) => t.type == 'DEPOTADMIN' || t.type == 'RETRAITADMIN')
//             .length;
//
//         return Container(
//           padding: EdgeInsets.all(12),
//           color: Colors.grey[850],
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceAround,
//             children: [
//               _buildStatItem('Dépôts', totalDepots, Colors.green),
//               _buildStatItem('Retraits', totalRetraits, Colors.orange),
//               _buildStatItem('Opérations Admin', totalAdmin.toDouble(), Colors.purple),
//             ],
//           ),
//         );
//       },
//     );
//   }
//
//   Widget _buildStatItem(String label, double value, Color color) {
//     return Column(
//       children: [
//         Text(
//           value >= 1000 ? '${(value/1000).toStringAsFixed(1)}k' : value.toStringAsFixed(0),
//           style: TextStyle(
//             color: color,
//             fontSize: 16,
//             fontWeight: FontWeight.bold,
//           ),
//         ),
//         SizedBox(height: 4),
//         Text(
//           label,
//           style: TextStyle(
//             color: Colors.grey[400],
//             fontSize: 10,
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildTransactionCard(TransactionSolde transaction) {
//     final isDepot = transaction.type == 'DEPOT' || transaction.type == 'DEPOTADMIN';
//     final color = _getTransactionColor(transaction.type);
//     final icon = _getTransactionIcon(transaction.type);
//     final typeText = _formatTransactionType(transaction.type);
//
//     return Card(
//       color: Colors.grey[900],
//       margin: EdgeInsets.only(bottom: 8),
//       elevation: 2,
//       child: ListTile(
//         contentPadding: EdgeInsets.all(16),
//         leading: Container(
//           width: 50,
//           height: 50,
//           decoration: BoxDecoration(
//             color: color.withOpacity(0.2),
//             shape: BoxShape.circle,
//             border: Border.all(color: color),
//           ),
//           child: Icon(icon, color: color, size: 24),
//         ),
//         title: Row(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             Text(
//               '${transaction.montant?.toStringAsFixed(2) ?? '0.00'} FCFA',
//               style: TextStyle(
//                 color: isDepot ? Colors.green : Colors.orange,
//                 fontSize: 16,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             Container(
//               padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//               decoration: BoxDecoration(
//                 color: color.withOpacity(0.1),
//                 borderRadius: BorderRadius.circular(12),
//                 border: Border.all(color: color),
//               ),
//               child: Text(
//                 typeText,
//                 style: TextStyle(
//                   color: color,
//                   fontSize: 10,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ),
//           ],
//         ),
//         subtitle: Column(
//           crossAxisAlignment: CrossAxisAlignment.start,
//           children: [
//             if (transaction.description != null && transaction.description!.isNotEmpty)
//               Text(
//                 transaction.description!,
//                 style: TextStyle(
//                   color: Colors.grey[400],
//                   fontSize: 12,
//                 ),
//                 maxLines: 2,
//                 overflow: TextOverflow.ellipsis,
//               ),
//             SizedBox(height: 4),
//             Text(
//               _formatDate(transaction.createdAt ?? 0),
//               style: TextStyle(
//                 color: Colors.grey[500],
//                 fontSize: 11,
//               ),
//             ),
//           ],
//         ),
//         trailing: Icon(
//           Icons.arrow_forward_ios,
//           color: Colors.grey[600],
//           size: 16,
//         ),
//         onTap: () {
//           _showTransactionDetails(transaction);
//         },
//       ),
//     );
//   }
//
//   String _formatDate(int timestamp) {
//     final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
//     final now = DateTime.now();
//     final today = DateTime(now.year, now.month, now.day);
//     final yesterday = today.subtract(Duration(days: 1));
//
//     if (date.isAfter(today)) {
//       return 'Aujourd\'hui à ${DateFormat('HH:mm').format(date)}';
//     } else if (date.isAfter(yesterday)) {
//       return 'Hier à ${DateFormat('HH:mm').format(date)}';
//     } else {
//       return DateFormat('dd/MM/yyyy à HH:mm').format(date);
//     }
//   }
// }

