import 'package:afrolook_api_client/afrolook_api_client.dart' show ApiException;
import 'package:afrotok/services/read_meter.dart';
import 'package:afrotok/pages/liveshop/live_shop_orders_page.dart';
import 'package:afrotok/layout/centered_content.dart';
import 'package:afrotok/layout/responsive_layout.dart';
import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/pages/afroshop/marketPlace/acceuil/home_afroshop.dart';
import 'package:afrotok/pages/auth/authTest/constants.dart';
import 'package:afrotok/pages/canaux/detailsCanal.dart';
import 'package:afrotok/pages/component/consoleWidget.dart';
import 'package:afrotok/pages/postComments.dart';
import 'package:afrotok/pages/chat/group/group_chat_page.dart';
import 'package:afrotok/pages/postDetails.dart';
import 'package:afrotok/pages/postDetailsVideo.dart';
import 'package:afrotok/pages/user/amis/mesAmis.dart';
import 'package:afrotok/pages/user/amis/pageMesInvitations.dart';
import 'dart:async';

import 'package:afrotok/pages/user/monetisation.dart';
import 'package:afrotok/l10n/tr.dart';
import 'package:afrotok/pages/notification_settings_page.dart';
import 'package:afrotok/widgets/feed/sections/social_follow_card.dart';
import 'package:afrotok/pages/music/music_page.dart';
import 'package:afrotok/services/api/chat_api.dart';
import 'package:afrotok/services/api/chat_mapper.dart';
import 'package:afrotok/services/api/notification_text.dart';
import 'package:afrotok/services/push_service.dart' show storeNavigationFromPush;
import 'package:afrotok/services/api/jeux_api.dart';
import 'package:afrotok/services/api/users_api.dart';
import 'package:afrotok/services/api/users_mapper.dart';
import 'package:afrotok/services/api/canal_mapper.dart';
import 'package:afrotok/services/api/post_mapper.dart';
import 'package:afrotok/services/api/lives_mapper.dart';
import 'package:afrotok/services/api/chat_api.dart' show LivesApi;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:afrotok/pages/studio/artist_marketplace.dart';
import 'package:afrotok/pages/user/userPubs/user_my_advertisements_page.dart';
import 'package:afrotok/pages/admin/AfrolookPub/afrolookAdminPubPage.dart';
import 'package:afrotok/pages/admin/moderation_reports_page.dart';
import 'package:afrotok/pages/admin/ads_regie_admin_page.dart';
import 'package:afrotok/pages/admin/seller_verifications_admin_page.dart';
import 'package:afrotok/pages/liveshop/live_shop_admin_page.dart';
import 'package:afrotok/providers/afroshop/categorie_produits_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/authProvider.dart';
import '../providers/postProvider.dart';
import 'UserServices/detailsUserService.dart';
import 'afroshop/marketPlace/acceuil/produit_details.dart';
import 'chronique/chroniquedetails.dart';
import 'LiveAgora/livePage.dart';
import 'LiveAgora/live_list_page.dart';
import 'LiveAgora/livesAgora.dart';
import 'component/showUserDetails.dart';
import '../theme/app_colors.dart';
import '../l10n/app_localizations.dart';
import 'cinema/cinema_channel_page.dart';
import 'cinema/cinema_player_page.dart';
import 'cinema/cinema_home_page.dart';
import 'cinema/cinema_creator_page.dart';
import '../services/api/cinema_api.dart';

class MesNotification extends StatefulWidget {
  const MesNotification({super.key});

  @override
  State<MesNotification> createState() => _MesNotificationState();
}

class _MesNotificationState extends State<MesNotification> {
  late AppColors _colors;
  late AppLocalizations _l10n;
  final Map<String, UserData> _userCache = {};
  final Map<String, Canal> _canalCache = {};
  bool _isHandlingNotification = false;
  bool _isMarkingAllRead = false;
  bool _showFilterMenu = false;
  String? _selectedTypeFilter;
  List<String> _availableTypes = [];

  static const int _pageSize = 60;

  // Liste plate de toutes les notifications chargées
  List<NotificationData> _notifications = [];
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _nextCursor;

  /// Message d'erreur (en français) du dernier chargement raté ; l'écran propose alors « Réessayer ». Aucun retour à Firebase.
  String? _loadError;

  /// Notifications non lues par type, telles que le serveur les compte (null tant qu'elles ne sont pas arrivées).
  Map<String, int>? _serverUnreadByType;

  int get _totalUnreadCount => _serverUnreadByType != null
      ? (_selectedTypeFilter != null ? (_serverUnreadByType![_selectedTypeFilter!] ?? 0) : _serverUnreadByType!.values.fold<int>(0, (a, b) => a + b))
      : _notifications.where((n) => !(n.is_open ?? true)).length;

  Future<void> _loadInitialNotifications() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      // Le serveur filtre par type quand un filtre est choisi
      final page = await ChatApi.notifications(limit: _pageSize, types: _selectedTypeFilter == null ? null : [_selectedTypeFilter!]);
      final items = page.items.map(notificationFromApi).toList();
      _prefetchRefs(items);
      if (!mounted) return;
      setState(() {
        _notifications = items;
        _isLoading = false;
        _nextCursor = page.next;
        _hasMore = page.next != null;
        // Auto-ouvrir le groupe avec la notification la plus récente (même tri que l'UI)
        String? mostRecentGroup;
        int mostRecentTs = 0;
        for (final n in items) {
          final g = _groupForType(n.type);
          if ((n.createdAt ?? 0) > mostRecentTs) {
            mostRecentTs = n.createdAt ?? 0;
            mostRecentGroup = g;
          }
        }
        for (final g in _groupTypes.keys) {
          _groupExpanded[g] = g == mostRecentGroup;
        }
        _recomputeGroupStats();
      });
      // Compteurs exacts par type et aperçus des groupes absents de cette page (le serveur compte tout, pas seulement les 60 dernières)
      unawaited(_loadGroupCounts());
      unawaited(_loadGroupSamples());
    } catch (e) {
      printVm("Erreur chargement notifications: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = ChatApi.message(e, fallback: _l10n.notifErrorOpening);
        });
      }
    }
  }

  void _prefetchRefs(List<NotificationData> items) {
    for (final n in items) {
      final embedded = n.userData;
      if (embedded != null && (embedded.id ?? '').isNotEmpty) {
        // Auteur déjà fourni par l'API (`actor`) : aucune lecture de profil
        _userCache.putIfAbsent(embedded.id!, () => embedded);
      }
      if (n.canal_id != null && n.canal_id!.isNotEmpty) {
        _loadCanalData(n.canal_id!);
      } else if (n.user_id != null && n.user_id!.isNotEmpty && !_userCache.containsKey(n.user_id!)) {
        _loadUserData(n.user_id!);
      }
    }
  }

  Future<void> _loadMoreNotifications() async {
    if (_isLoadingMore || !_hasMore || _nextCursor == null) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await ChatApi.notifications(cursor: _nextCursor, limit: _pageSize, types: _selectedTypeFilter == null ? null : [_selectedTypeFilter!]);
      final items = page.items.map(notificationFromApi).toList();
      _prefetchRefs(items);
      if (!mounted) return;
      setState(() {
        _notifications = [..._notifications, ...items];
        _isLoadingMore = false;
        _nextCursor = page.next;
        _hasMore = page.next != null;
        _recomputeGroupStats();
      });
    } catch (e) {
      printVm("Erreur chargement plus de notifications: $e");
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  final Map<String, int> _groupUnreadCounts = {};
  // Notifications d'aperçu par groupe (tirées des pages déjà chargées)
  final Map<String, List<NotificationData>> _groupSamples = {};

  /// Compteurs et aperçus par groupe. Non lus : comptés par le serveur (tous les types, pas seulement les pages chargées) dès qu'ils sont arrivés,
  /// sinon sur les notifications chargées. Aperçus : tirés des pages chargées, sinon de la requête par type ([_loadGroupSamples]).
  void _recomputeGroupStats() {
    for (final entry in _groupTypes.entries) {
      final mine = _notifications.where((n) => entry.value.contains((n.type ?? '').toUpperCase())).toList()
        ..sort((a, b) => (b.createdAt ?? 0).compareTo(a.createdAt ?? 0));
      final server = _serverUnreadByType;
      _groupUnreadCounts[entry.key] = server != null
          ? entry.value.fold<int>(0, (a, t) => a + (server[t] ?? 0))
          : mine.where((n) => !(n.is_open ?? true)).length;
      if (mine.isNotEmpty) _groupSamples[entry.key] = mine.take(10).toList();
    }
  }

  /// Pastilles : non lus par type, comptés par le serveur.
  Future<void> _loadGroupCounts() async {
    try {
      final counts = await ChatApi.unreadCountsByType();
      if (!mounted) return;
      setState(() {
        _serverUnreadByType = counts;
        _recomputeGroupStats();
      });
    } catch (e) {
      printVm("Erreur compteurs de notifications par type: $e"); // les pastilles retombent sur les pages chargées
    }
  }

  /// Aperçu des groupes qui n'ont rien dans les dernières notifications chargées (les plus anciennes d'un type ne sont pas dans la première page).
  Future<void> _loadGroupSamples() async {
    if (_selectedTypeFilter != null) return;
    final missing = _groupTypes.entries.where((e) => !_notifications.any((n) => e.value.contains((n.type ?? '').toUpperCase()))).toList();
    if (missing.isEmpty) return;
    await Future.wait(missing.map((entry) async {
      try {
        final page = await ChatApi.notifications(limit: 10, types: entry.value);
        final items = page.items.map(notificationFromApi).toList();
        _prefetchRefs(items);
        if (items.isNotEmpty) _groupSamples[entry.key] = items;
      } catch (e) {
        printVm("Erreur aperçu des notifications ${entry.key}: $e");
      }
    }));
    if (mounted) setState(() {});
  }

  /// Une notification vient d'être lue : le compteur du serveur baisse d'un cran pour son type.
  void _decrementServerUnread(NotificationData n) {
    final server = _serverUnreadByType;
    final t = (n.type ?? '').toUpperCase();
    if (server != null && (server[t] ?? 0) > 0) server[t] = server[t]! - 1;
    _recomputeGroupStats();
  }

  late UserAuthProvider _authProvider;
  late PostProvider _postProvider;

  // Types par défaut à afficher
  final List<String> _defaultTypes = [
    'NEWPOST',
    'INVITATION',
    'PARRAINAGE',
    'COMMENT',
    'COMMENTAIRE',
    'FAVORITE'
  ];

  // ── Groupes accordion ──
  // Types du lot B2 rangés : MENTION et REPLY avec les commentaires, COMMENT_LIKE et LIKE avec les j'aime, REPOST avec les publications,
  // FOLLOW_CANAL avec les abonnés, SUPPORT avec les gains (le créateur reçoit une pièce).
  static const Map<String, List<String>> _groupTypes = NotificationText.groupTypes;

  static const Map<String, IconData> _groupIcons = {
    'J\'aime':                    Icons.favorite_border,
    'Commentaires':               Icons.chat_bubble_outline,
    'Abonnés':                    Icons.person_add_alt_1_outlined,
    'Messages':                   Icons.mark_chat_unread_outlined,
    'Publications & Lives':       Icons.play_circle_outline,
    'Articles & Contenus':        Icons.article_outlined,
    'Récompenses':                Icons.emoji_events_outlined,
    'Gains & Parrainages':        Icons.monetization_on_outlined,
    'Afrolook':                   Icons.verified_outlined,
    'Rappels':                    Icons.notifications_active_outlined,
  };

  final Map<String, bool> _groupExpanded = {
    'J\'aime':                    false,
    'Commentaires':               false,
    'Abonnés':                    false,
    'Messages':                   false,
    'Publications & Lives':       false,
    'Articles & Contenus':        false,
    'Récompenses':                false,
    'Gains & Parrainages':        false,
    'Afrolook':                   false,
    'Rappels':                    false,
  };

  // Nombre de notifications visibles par groupe (2 au départ, +5 à chaque "Voir plus")
  final Map<String, int> _groupVisibleCount = {};

  String _groupForType(String? type) {
    if (type == null) return 'Afrolook';
    for (final entry in _groupTypes.entries) {
      if (entry.value.contains(type.toUpperCase())) return entry.key;
    }
    return 'Afrolook';
  }

  @override
  void initState() {
    super.initState();
    _authProvider = Provider.of<UserAuthProvider>(context, listen: false);
    _postProvider = Provider.of<PostProvider>(context, listen: false);
    _loadAvailableTypes();
    _retryPendingMarkAll(); // termine un « tout marquer comme vu » resté en attente (hors ligne)
    _loadInitialNotifications(); // charge ensuite les compteurs par type et les aperçus des groupes
  }

  Future<void> _loadAvailableTypes() async {
    try {
      // Types proposés au filtre : ceux des groupes de la page (le serveur filtre sur ces valeurs)
      setState(() {
        _availableTypes = _groupTypes.values.expand((t) => t).toList();
      });
    } catch (e) {
      printVm("Erreur chargement types: $e");
    }
  }


  Future<UserData?> _fetchUser(String userId) async {
    if (_userCache.containsKey(userId)) return _userCache[userId];
    try {
      final u = userFromApi(await UsersApi.publicProfile(userId));
      u.id ??= userId;
      _userCache[userId] = u;
      return u;
    } catch (e) {
      printVm("Erreur chargement user $userId: $e");
      return null;
    }
  }

  Future<Canal?> _fetchCanal(String canalId) async {
    if (_canalCache.containsKey(canalId)) return _canalCache[canalId];
    try {
      final c = canalFromApi(JeuxApi.map(await JeuxApi.client.get('/channels/$canalId')));
      c.id ??= canalId;
      _canalCache[canalId] = c;
      return c;
    } catch (e) {
      printVm("Erreur chargement canal $canalId: $e");
      return null;
    }
  }

  Future<void> _loadUserData(String userId) async {
    final userData = await _fetchUser(userId);
    if (userData == null || !mounted) return;
    // Mettre à jour les notifications avec les données utilisateur
    for (var notif in _notifications) {
      if (notif.user_id == userId && notif.canal_id == null) {
        notif.userData = userData;
      }
    }
    setState(() {});
  }

  Future<void> _loadCanalData(String canalId) async {
    if (await _fetchCanal(canalId) != null && mounted) setState(() {});
  }

  Widget _getNotificationIcon(NotificationData notification) {
    const double iconSize = 20.0;

    switch (notification.type) {
      case 'MESSAGE':
        return _buildIconContainer(Icons.message, _colors.danger, iconSize);
      case 'POST':
      case 'NEWPOST':
        return _buildIconContainer(Icons.post_add, _colors.danger, iconSize);
      case 'INVITATION':
        return _buildIconContainer(Icons.person_add, _colors.warning, iconSize);
      case 'ARTICLE':
        return _buildIconContainer(Icons.shopping_bag, _colors.info, iconSize);
      case 'SERVICE':
        return _buildIconContainer(Icons.handyman, _colors.success, iconSize);
      case 'CHALLENGE':
        return _buildIconContainer(Icons.emoji_events, _colors.warning, iconSize);
      case 'ACCEPTINVITATION':
        return _buildIconContainer(Icons.people, _colors.accent, iconSize);
      case 'PARRAINAGE':
        return _buildIconContainer(Icons.attach_money, _colors.success, iconSize);
      case 'FAVORITE':
        return _buildIconContainer(Icons.favorite, _colors.danger, iconSize);
      case 'COMMENT':
      case 'COMMENTAIRE':
      case 'CINEMA_COMMENT':
      case 'CINEMA_REPLY':
        return _buildIconContainer(Icons.comment, _colors.info, iconSize);
      case 'CINEMA_EPISODE':
      case 'CINEMA_CREATOR':
        return _buildIconContainer(Icons.movie_rounded, _colors.warning, iconSize);
      default:
        // MENTION, COMMENT_LIKE, REPOST, SUPPORT, FOLLOW_CANAL, LIKE, REPLY
        final look = NotificationText.look(notification.type);
        if (look != null) {
          final color = switch (look.tone) {
            0 => _colors.danger,
            1 => _colors.info,
            2 => _colors.success,
            _ => _colors.warning,
          };
          return _buildIconContainer(look.icon, color, iconSize);
        }
        return _buildIconContainer(Icons.notifications, _colors.textSecondary, iconSize);
    }
  }

  Widget _buildIconContainer(IconData icon, Color color, double size) {
    return Container(
      padding: EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays < 1) {
      if (difference.inHours < 1) {
        if (difference.inMinutes < 1) {
          return _l10n.notifJustNow;
        } else {
          return _l10n.notifMinutesAgo(difference.inMinutes);
        }
      } else {
        return _l10n.notifHoursAgo(difference.inHours);
      }
    } else if (difference.inDays < 7) {
      return _l10n.notifDaysAgo(difference.inDays);
    } else {
      return DateFormat('dd/MM/yy').format(dateTime);
    }
  }

  void _showUserProfile(String userId) {
    final user = _userCache[userId];
    if (user != null) {
      double w = MediaQuery.of(context).size.width;
      double h = MediaQuery.of(context).size.height;
      showUserDetailsModalDialog(user, w, h, context);
    }
  }

  void _navigateToCanal(String canalId) {
    final canal = _canalCache[canalId];
    if (canal != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CanalDetails(canal: canal),
        ),
      );
    } else {
      _showErrorSnackBar(_l10n.notifChannelNotFound);
    }
  }

  Future<void> _handleNotificationTap(NotificationData notification) async {
    if (_isHandlingNotification) return;

    setState(() {
      _isHandlingNotification = true;
    });

    // Afficher l'indicateur de chargement
    _showLoadingOverlay();

    try {
      // Marquer comme lu dans Firestore
      if (!notification.is_open!) {
        await ChatApi.markNotificationRead(notification.id!).timeout(const Duration(seconds: 5));

        // Mettre à jour localement
        setState(() {
          notification.is_open = true;
          _decrementServerUnread(notification);
        });
      }

      // Naviguer vers la cible
      await _navigateToNotificationTarget(notification);

    } catch (e) {
      printVm("Erreur traitement notification: $e");
      _showErrorSnackBar(_l10n.notifErrorOpening);
      _hideLoadingOverlay();
      setState(() {
        _isHandlingNotification = false;
      });
    }
  }

  bool _overlayShown = false;

  void _showLoadingOverlay() {
    if (_overlayShown) return;
    _overlayShown = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            elevation: 0,
            child: Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _colors.background.withOpacity(0.9),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(_colors.primary),
                  ),
                  SizedBox(height: 16),
                  Text(
                    _l10n.notifLoadingEllipsis,
                    style: TextStyle(
                      color: _colors.textPrimary,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _hideLoadingOverlay() {
    // ne retirer le voile que s'il est affiché : un second retrait fermerait la page des notifications elle-même
    if (!_overlayShown) return;
    _overlayShown = false;
    if (mounted) Navigator.of(context, rootNavigator: true).pop();
  }

  /// Notification sans page propre (information) : on montre son texte, au lieu d'une page vide ou d'une erreur.
  Future<void> _showInfoDialog(NotificationData n) async {
    _hideLoadingOverlay();
    if (!mounted) return;
    final title = (n.titre ?? '').trim();
    final text = (NotificationText.sentence(n.type, body: n.description) ?? n.description ?? '').trim();
    if (title.isNotEmpty || text.isNotEmpty) {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: title.isEmpty ? null : Text(title),
          content: Text(text),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).okButtonLabel))],
        ),
      );
    }
    if (mounted) setState(() => _isHandlingNotification = false);
  }

  /// Page ouverte depuis une notification, puis retour à l'état normal.
  Future<void> _replyCinema(NotificationData notification) async {
    final episode = (notification.post_id ?? '').trim();
    final comment = notification.comment_id;
    if (episode.isEmpty) return;
    final text = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ctx.tr('Répondre au commentaire')),
        content: TextField(controller: text, autofocus: true, maxLength: 200, maxLines: 3, minLines: 1, decoration: InputDecoration(hintText: notification.description)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Annuler'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Répondre'))),
        ],
      ),
    );
    if (ok != true || text.text.trim().isEmpty || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final sent = context.tr('Réponse envoyée.');
    try {
      await CinemaApi.comment(episode, text.text.trim(), parentId: comment);
      messenger.showSnackBar(SnackBar(content: Text(sent)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(CinemaApi.message(e))));
    }
  }

  Future<void> _openPage(Widget page) async {
    _hideLoadingOverlay();
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) setState(() => _isHandlingNotification = false);
  }

  Future<void> _navigateToNotificationTarget(NotificationData notification) async {
    try {
      switch (notification.type) {
        case 'MESSAGE':
          // un message qui désigne un post (réponse, partage) ouvre ce post ; sinon c'est une simple information
          if ((notification.post_id ?? '').isNotEmpty) {
            await _handlePostNotification(notification);
          } else {
            await _showInfoDialog(notification);
          }
          break;
        case 'GROUP_MESSAGE':
          // message de groupe : ouvre le groupe (le texte n'est jamais dans la notification)
          final gid = notification.group_id ?? '';
          if (gid.isEmpty) {
            await _showInfoDialog(notification);
          } else {
            _hideLoadingOverlay();
            await _openPage(GroupChatPage(groupId: gid, groupName: notification.titre ?? 'Groupe'));
          }
          break;
        case 'GAIN':
        case 'WEEKLY_REWARD':
        case 'DEFI_WIN':
        // argent (26/11/2026) : pièces créditées, recharge, paiement non validé, remboursement, retraits → le portefeuille
        case 'PAY_COINS':
        case 'PAY_DEPOSIT':
        case 'PAY_FAILED':
        case 'PAY_REFUND':
        case 'WITHDRAW_SENT':
        case 'WITHDRAW_PAID':
        case 'WITHDRAW_REJECTED':
          await _openPage(MonetisationPage());
          break;
        case 'ORDER_NEW':
        case 'ORDER_VALIDATED':
        case 'ORDER_FEE':
        case 'ORDER_SHIPPED':
        case 'ORDER_RECEIVED':
        case 'ORDER_CANCELLED':
        case 'ORDER_DISPUTE':
        case 'ORDER_RESOLVED':
        case 'OFFER_NEW':
        case 'OFFER_REPLY':
        case 'SALE_PAID':
          // vente en direct : commandes, ventes et offres
          await _openPage(const LiveShopOrdersPage());
          break;
        case 'PROFILE_LIKE':
        case 'USER':
          final profileId = notification.user_id;
          if (profileId != null && profileId.isNotEmpty) {
            _hideLoadingOverlay();
            _showUserProfile(profileId);
            setState(() => _isHandlingNotification = false);
          } else {
            await _showInfoDialog(notification);
          }
          break;
        case 'MUSIC':
          await _openPage(const MusicPage());
          break;
        case 'CINEMA_EPISODE':
        case 'CINEMA_COMMENT':
        case 'CINEMA_REPLY':
          // contenu du Cinéma : sa page, avec la réponse prête pour un commentaire
          await _openPage((notification.post_id ?? '').isEmpty
              ? const CinemaHomePage()
              : CinemaPlayerPage(episodeId: notification.post_id!.trim(), replyTo: notification.type == 'CINEMA_EPISODE' ? null : notification.comment_id));
          break;
        case 'CINEMA_CREATOR':
          await _openPage(const CinemaCreatorPage());
          break;
        case 'REPOST':
        case 'VIRAL':
        case 'FRIEND_ACTIVITY':
        case 'COMMENT_LIKE':
        case 'MENTION':
        case 'SUPPORT':
        case 'LIKE':
        case 'REPLY':
        case 'VIDEO_REPLY':
        case 'POST_REVIEW':   // contrôle IA (04/12/2026) : ouvrir la publication concernée
        case 'POST_APPROVED':
        case 'POST_REFUSED':
          if ((notification.post_id ?? '').isNotEmpty) {
            await _handlePostNotification(notification);
          } else {
            await _showInfoDialog(notification);
          }
          break;
        case 'POST':
          await _handlePostNotification(notification);
          break;
        case 'NEWPOST':
        case 'REPOST_FEED':
        case 'RAPPEL_TRENDING':
          await _handlePostNotification(notification);
          break;
        case 'NEWPOST_GROUP':
        case 'RAPPEL_FEED':
        case 'RAPPEL_RETOUR':
        case 'RAPPEL_ACTIVITE':
          // nouveautés du fil, retour, activité : la liste ou le fil sont la bonne page
          _hideLoadingOverlay();
          setState(() => _isHandlingNotification = false);
          if (notification.type != 'RAPPEL_ACTIVITE' && mounted) Navigator.of(context).maybePop();
          break;
        case 'INVITATION':
          _hideLoadingOverlay();
          Navigator.push(context, MaterialPageRoute(
            builder: (context) => MesInvitationsPage(context: context),
          )).then((_) {
            setState(() {
              _isHandlingNotification = false;
            });
          });
          break;
      // 🔥 NOUVEAU CAS POUR CHRONIQUES
        case 'CHRONIQUE':
          _hideLoadingOverlay();
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ChroniqueDetailPage(
                initialChroniqueId: notification.post_id!,
              ),
            ),
          ).then((_) {
            setState(() {
              _isHandlingNotification = false;
            });
          });
          break;
        case 'ARTICLE':
          _hideLoadingOverlay();
          Navigator.push(context, MaterialPageRoute(
            builder: (context) => ProduitDetail(productId: notification.post_id!),
          )).then((_) {
            setState(() {
              _isHandlingNotification = false;
            });
          });
          break;
        case 'LIVE':
          await _handleLiveNotification(notification);
          break;
        case 'SERVICE':
          await _handleServiceNotification(notification);
          break;
        case 'ACCEPTINVITATION':
          _hideLoadingOverlay();
          Navigator.push(context, MaterialPageRoute(
            builder: (context) => MesAmis(context: context),
          )).then((_) {
            setState(() {
              _isHandlingNotification = false;
            });
          });
          break;
        case 'ABONNER':
          // Si l'abonnement concerne un canal, ouvrir la page du canal.
          // Sinon, ouvrir le profil de l'abonné.
          final abonnerCanalId = notification.canal_id;
          if (abonnerCanalId != null && abonnerCanalId.isNotEmpty) {
            final canalFound = await _fetchCanal(abonnerCanalId);
            _hideLoadingOverlay();
            if (!mounted) return;
            if (canalFound != null) {
              final canal = canalFound;
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => CanalDetails(canal: canal),
              )).then((_) => setState(() => _isHandlingNotification = false));
            } else {
              setState(() => _isHandlingNotification = false);
            }
          } else {
            final subscriberUserId = notification.user_id;
            if (subscriberUserId != null && subscriberUserId.isNotEmpty) {
              // Récupérer depuis le cache ou Firestore
              await _fetchUser(subscriberUserId);
              _hideLoadingOverlay();
              if (!mounted) return;
              _showUserProfile(subscriberUserId);
            } else {
              _hideLoadingOverlay();
            }
            setState(() => _isHandlingNotification = false);
          }
          break;
        case 'STAFF_MODERATION':
          // publication retenue par le contrôle IA (équipe) : la file de modération
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const ModerationReportsPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'STAFF_VERIF':
          // Identité de vendeur à vérifier (équipe)
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const SellerVerificationsAdminPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'STAFF_ADS':
          // Profil annonceur ou diffuseur à valider (équipe) : administration de la régie
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdsRegieAdminPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'STAFF_FRAUD':
          // Gains de partage bloqués (équipe) : régie, liste des partageurs
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdsRegieAdminPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'STAFF_DISPUTE':
          // Litige de commande (équipe)
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveShopAdminPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'BOOST_SOUMIS':
          // Boost à valider (équipe seulement) : file de validation des annonces
          _hideLoadingOverlay();
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AdvertisementManagementPage()));
          if (mounted) setState(() => _isHandlingNotification = false);
          break;
        case 'CANAL_ADMIN':
        case 'FOLLOW_CANAL':
          final canalId = notification.canal_id;
          if (canalId != null && canalId.isNotEmpty) {
            final canalFound = await _fetchCanal(canalId);
            _hideLoadingOverlay();
            if (!mounted) return;
            if (canalFound != null) {
              final canal = canalFound;
              Navigator.push(context, MaterialPageRoute(
                builder: (_) => CanalDetails(canal: canal),
              )).then((_) => setState(() => _isHandlingNotification = false));
            } else {
              setState(() => _isHandlingNotification = false);
            }
          } else {
            _hideLoadingOverlay();
            setState(() => _isHandlingNotification = false);
          }
          break;
        case 'PARRAINAGE':
          _hideLoadingOverlay();
          Navigator.push(context, MaterialPageRoute(
            builder: (context) => MonetisationPage(),
          )).then((_) {
            setState(() {
              _isHandlingNotification = false;
            });
          });
          break;
        case 'FAVORITE':
        // Pour les favoris, on va sur le post
          await _handlePostNotification(notification);
          break;
        case 'COMMENT':
        case 'COMMENTAIRE':
          await _handlePostNotification(notification);
          break;
        case 'COMPTE_OFFICIEL':
          // Messages de service (musiques et publicités) : `post_data_type` indique l'écran à ouvrir
          _hideLoadingOverlay();
          final Widget? page = switch (notification.post_data_type) {
            'MY_SOUND' => const MyArtistSoundsPage(),
            'MY_AD' => const UserMyAdvertisementsPage(),
            'ADMIN_SOUNDS' => const AdminArtistSoundsPage(),
            'ADMIN_ADS' => const AdvertisementManagementPage(),
            _ => null,
          };
          if (page != null) {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
          }
          setState(() {
            _isHandlingNotification = false;
          });
          break;
        default:
          // rappels (quiz, étude, conte, gains, journal…) : même page qu'au toucher du push (16/11/2026)
          if ((notification.type ?? '').startsWith('RAPPEL_') || notification.type == 'NEWS') {
            _hideLoadingOverlay();
            setState(() => _isHandlingNotification = false);
            await storeNavigationFromPush({'type_notif': notification.type, 'post_id': notification.post_id ?? ''});
            break;
          }
          // SUPPORT, CERTIFICATION, MARKETING… : pas de page de détails d'un post, on montre le texte de la notification
          await _showInfoDialog(notification);
          break;
      }
    } catch (e) {
      _hideLoadingOverlay();
      printVm("Erreur navigation: $e");
      _showErrorSnackBar(_l10n.notifErrorOpening);
      setState(() {
        _isHandlingNotification = false;
      });
    }
  }

  Future<void> _handleLiveNotification(NotificationData notification) async {
    final liveId = notification.post_id;
    try {
      if (liveId == null || liveId.isEmpty) {
        _hideLoadingOverlay();
        Navigator.push(context, MaterialPageRoute(builder: (_) => LiveListPage()));
        setState(() => _isHandlingNotification = false);
        return;
      }
      final apiLive = await LivesApi.get(liveId);
      _hideLoadingOverlay();
      if (!mounted) return;
      final host = await _fetchUser('${apiLive['host_id']}');
      final live = postLiveFromApi(apiLive, hostName: host?.pseudo ?? '', hostImage: host?.imageUrl ?? '');
      if (live.isLive) {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => LivePage(
            liveId: live.liveId!,
            isHost: false,
            hostName: live.hostName ?? '',
            hostImage: live.hostImage ?? '',
            isInvited: false,
            postLive: live,
          ),
        )).then((_) => setState(() => _isHandlingNotification = false));
        return;
      }
      // Live terminé ou introuvable → liste des lives
      Navigator.push(context, MaterialPageRoute(builder: (_) => LiveListPage()))
          .then((_) => setState(() => _isHandlingNotification = false));
    } catch (_) {
      _hideLoadingOverlay();
      if (mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => LiveListPage()))
            .then((_) => setState(() => _isHandlingNotification = false));
      }
    }
  }

  /// Récupère un post directement par son ID (lecture unique, sans filtre type).
  /// Lit le post visé par la notification. Rend null SEULEMENT si le post n'existe plus (404) ; toute autre erreur (réseau, serveur, données illisibles) est
  /// renvoyée à l'appelant pour qu'il dise « erreur de chargement » (avec la cause dans les APK de test) au lieu d'un faux « post introuvable ».
  Future<Post?> _fetchPostById(String postId) async {
    try {
      final j = JeuxApi.map(await JeuxApi.client.get('/posts/$postId')).cast<String, dynamic>();
      if (j.isEmpty) return null;
      final post = postFromApi(j);
      post.id = postId;
      return post;
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      printVm('❌ Notification : lecture du post $postId impossible (${e.status} ${e.message})');
      rethrow;
    } catch (e, st) {
      printVm('❌ Notification : post $postId illisible : $e\n$st');
      rethrow;
    }
  }

  Future<void> _handlePostNotification(NotificationData notification) async {
    printVm("notification data : ${notification.toJson()}");
    final postId = notification.post_id;
    if (postId == null || postId.isEmpty) {
      // pas de post désigné : cette notification n'a pas de page de détails, on montre son texte
      await _showInfoDialog(notification);
      return;
    }
    try {
      // Fetch unique par doc ID — rapide, indépendant du type
      final post = await _fetchPostById(postId);
      if (post == null) {
        // post supprimé depuis : information neutre (pas une erreur)
        _hideLoadingOverlay();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_l10n.notifPostNotFound)));
          setState(() => _isHandlingNotification = false);
        }
        return;
      }

      _hideLoadingOverlay();
      // mention, réponse, commentaire, j'aime d'un commentaire : les commentaires, ouverts sur le commentaire concerné et mis en évidence
      final commentId = notification.comment_id;
      if (commentId != null && commentId.isNotEmpty) {
        await openCommentThread(context, post, commentId);
        if (mounted) setState(() => _isHandlingNotification = false);
        return;
      }
      final isVideo = post.dataType == PostDataType.VIDEO.name ||
          notification.post_data_type == 'VIDEO' ||
          (post.url_media?.contains('.mp4') == true) ||
          (post.url_media?.contains('.mov') == true);
      final isComment = notification.post_data_type == 'COMMENT' ||
          notification.type == 'COMMENT' ||
          notification.type == 'COMMENTAIRE';

      final cinema = cinemaPageForNotification(post.urlLink, notification.type);
      if (isComment) {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => PostComments(post: post),
        )).then((_) => setState(() => _isHandlingNotification = false));
      } else if (cinema != null) {
        // partage d'un épisode ou d'une série : la vidéo elle-même, pas la publication
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => cinema,
        )).then((_) => setState(() => _isHandlingNotification = false));
      } else if (isVideo) {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => VideoYoutubePageDetails(initialPost: post),
        )).then((_) => setState(() => _isHandlingNotification = false));
      } else {
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => DetailsPost(post: post),
        )).then((_) => setState(() => _isHandlingNotification = false));
      }
    } catch (e) {
      _hideLoadingOverlay();
      printVm("Erreur post notification: $e");
      // APK de test : la cause est affichée pour pouvoir la corriger ; version des boutiques : message simple
      _showErrorSnackBar(const bool.fromEnvironment('TEST_BUILD') ? '${_l10n.notifErrorLoadingPost} : $e' : _l10n.notifErrorLoadingPost);
      setState(() {
        _isHandlingNotification = false;
      });
    }
  }

  Future<void> _handleServiceNotification(NotificationData notification) async {
    try {
      final services = await _postProvider.getUserServiceById(notification.post_id!);
      if (services.isNotEmpty) {
        final service = services.first;
        // La vue est comptée par le serveur à l'ouverture du détail (une par personne, jamais le créateur).

        _hideLoadingOverlay();
        Navigator.push(context, MaterialPageRoute(
          builder: (context) => DetailUserServicePage(data: service),
        )).then((_) {
          setState(() {
            _isHandlingNotification = false;
          });
        });
      } else {
        _hideLoadingOverlay();
        _showErrorSnackBar(_l10n.notifServiceNotFound);
        setState(() {
          _isHandlingNotification = false;
        });
      }
    } catch (e) {
      _hideLoadingOverlay();
      printVm("Erreur service notification: $e");
      _showErrorSnackBar(_l10n.notifErrorLoadingService);
      setState(() {
        _isHandlingNotification = false;
      });
    }
  }

  /// Nouvelle publication dans un canal : l'expéditeur affiché est le canal (nom et image), pas la personne qui a posté.
  /// Les likes et commentaires sur un post de canal gardent, eux, l'avatar de l'acteur.
  bool _isCanalPost(NotificationData n) => n.canal_id != null && n.canal_id!.isNotEmpty && n.type == 'POST';

  String? _canalImageOf(NotificationData n) {
    final fromCache = _canalCache[n.canal_id]?.urlImage;
    if (fromCache != null && fromCache.isNotEmpty) return fromCache;
    return (n.media_url != null && n.media_url!.isNotEmpty) ? n.media_url : null;
  }

  Widget _buildProfileAvatar(NotificationData notification) {
    final isUnread = !notification.is_open!;
    final isCanalNotification = notification.canal_id != null && notification.canal_id!.isNotEmpty;
    final isCanalPost = _isCanalPost(notification);
    // Like / commentaire : avatar de l'acteur. Nouveau post de canal : avatar du canal.
    final user = _userCache[notification.user_id];
    final String? avatarUrl = isCanalPost ? _canalImageOf(notification) : user?.imageUrl;

    Color borderColor;
    if (isUnread) {
      if (notification.type == 'FAVORITE' || notification.type == 'LIKE') {
        borderColor = _colors.danger;
      } else if (isCanalNotification || notification.type == 'COMMENT' || notification.type == 'COMMENTAIRE') {
        borderColor = _colors.info;
      } else {
        borderColor = _colors.danger;
      }
    } else {
      borderColor = _colors.border;
    }

    return GestureDetector(
      onTap: () {
        if (isCanalPost) {
          _navigateToCanal(notification.canal_id!);
        } else if (user != null && notification.user_id != null) {
          _showUserProfile(notification.user_id!);
        }
      },
      child: Stack(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: isUnread ? 2 : 1),
            ),
            child: CircleAvatar(onBackgroundImageError: (avatarUrl != null && avatarUrl.isNotEmpty) ? (Object _, StackTrace? __) {} : null,
              radius: 22,
              backgroundColor: _colors.surfaceVariant,
              backgroundImage: (avatarUrl != null && avatarUrl.isNotEmpty) ? NetworkImage(avatarUrl) : null,
              child: (avatarUrl == null || avatarUrl.isEmpty)
                  ? Icon(isCanalPost ? Icons.group : Icons.person, color: _colors.textSecondary)
                  : null,
            ),
          ),
          // Badge canal (remplace le badge vérifié si c'est un post de canal)
          if (isCanalNotification)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: _colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: _colors.info),
                ),
                child: Icon(Icons.group, color: _colors.info, size: 14),
              ),
            )
          else if (user?.isVerify ?? false)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: _colors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: _colors.border),
                ),
                child: Icon(Icons.verified, color: _colors.info, size: 14),
              ),
            ),
          // Badge type d'action
          if (notification.type == 'FAVORITE' || notification.type == 'LIKE')
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(2),
                decoration: BoxDecoration(color: _colors.surface, shape: BoxShape.circle),
                child: Icon(Icons.favorite, color: _colors.danger, size: 12),
              ),
            ),
        ],
      ),
    );
  }

  String _getSenderName(NotificationData notification) {
    // Nouveau post de canal : nom du canal. Sinon : nom de l'acteur (qui a aimé/commenté)
    if (_isCanalPost(notification)) {
      final titre = _canalCache[notification.canal_id]?.titre;
      if (titre != null && titre.isNotEmpty) return '#$titre';
      final fromNotif = (notification.titre ?? '').replaceAll(RegExp(r'\s+a posté\s*$'), '').trim();
      if (fromNotif.isNotEmpty) return fromNotif;
    }
    final user = _userCache[notification.user_id];
    return user?.pseudo ?? user?.prenom ?? _l10n.profileDefaultUser;
  }

  Widget _buildNotificationTrailing(NotificationData notification, bool isUnread, Color unreadColor) {
    final hasPost = notification.post_id?.isNotEmpty ?? false;
    final hasThumbnail = (notification.post_thumbnail?.isNotEmpty ?? false) && hasPost;
    // Type du contenu (`post_data_type` de l'API : IMAGE, VIDEO, AUDIO ou TEXT) : vidéo = pastille de lecture ; audio ou texte sans miniature = icône
    final dataType = (notification.post_data_type ?? '').toUpperCase();
    final typeIcon = switch (dataType) {
      'VIDEO' => Icons.play_circle_fill_rounded,
      'AUDIO' => Icons.graphic_eq_rounded,
      'TEXT' => Icons.notes_rounded,
      _ => Icons.image,
    };

    if (!hasThumbnail && hasPost && (dataType == 'AUDIO' || dataType == 'TEXT' || dataType == 'VIDEO')) {
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(color: _colors.surfaceVariant, borderRadius: BorderRadius.circular(8)),
            child: Icon(typeIcon, color: _colors.textSecondary, size: 24),
          ),
          if (isUnread)
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(color: unreadColor, shape: BoxShape.circle, border: Border.all(color: _colors.surface, width: 1.5)),
              ),
            ),
        ],
      );
    }

    if (!hasThumbnail) {
      return isUnread
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: unreadColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: unreadColor.withOpacity(0.5), blurRadius: 4, spreadRadius: 1),
                ],
              ),
            )
          : const SizedBox.shrink();
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            notification.post_thumbnail!,
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: _colors.surfaceVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(typeIcon, color: _colors.textSecondary, size: 20),
            ),
          ),
        ),
        if (dataType == 'VIDEO')
          const Positioned.fill(child: Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white70, size: 22))),
        if (isUnread)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: unreadColor,
                shape: BoxShape.circle,
                border: Border.all(color: _colors.surface, width: 1.5),
                boxShadow: [
                  BoxShadow(color: unreadColor.withOpacity(0.5), blurRadius: 4, spreadRadius: 1),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNotificationItem(NotificationData notification) {
    final isUnread = !notification.is_open!;
    final senderName = _getSenderName(notification);

    // Déterminer si c'est une notification de canal
    final isCanalNotification = notification.canal_id != null && notification.canal_id!.isNotEmpty;
    final isFavorite = notification.type == 'FAVORITE';
    final isComment = notification.type == 'COMMENT' || notification.type == 'COMMENTAIRE';

    // Couleur spécifique selon le type
    Color getUnreadColor() {
      if (isFavorite) return _colors.danger;
      if (isComment) return _colors.info;
      if (isCanalNotification) return _colors.info;
      return _colors.danger;
    }

    return Container(
      decoration: BoxDecoration(
        color: isUnread
            ? (isFavorite
            ? _colors.danger.withOpacity(0.08)
            : (isCanalNotification
            ? _colors.info.withOpacity(0.08)
            : _colors.danger.withOpacity(0.08)))
            : Colors.transparent,
        border: isUnread
            ? Border.all(
            color: getUnreadColor().withOpacity(0.2),
            width: 1)
            : null,
        borderRadius: BorderRadius.circular(12),
      ),
      margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: () => _handleNotificationTap(notification),
          leading: _buildProfileAvatar(notification),
          title: Row(
            children: [
              Expanded(
                child: RichText(
                  text: TextSpan(
                    style: TextStyle(
                      color: _colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    children: NotificationText.composedByServer(notification.type) && (notification.titre ?? '').isNotEmpty
                        ? [
                            // 16/11/2026 : « @ana a publié une vidéo », « Le post du moment »… puis le début du texte
                            TextSpan(text: notification.titre, style: TextStyle(fontWeight: FontWeight.bold, color: isUnread ? _colors.danger : _colors.textPrimary)),
                            if ((notification.description ?? '').isNotEmpty)
                              TextSpan(text: '\n${notification.description}', style: TextStyle(color: isUnread ? _colors.textPrimary : _colors.textSecondary)),
                          ]
                        : [
                      TextSpan(
                        text: senderName,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isUnread
                              ? (isFavorite
                              ? _colors.danger
                              : (isCanalNotification ? _colors.info : _colors.danger))
                              : _colors.textPrimary,
                        ),
                      ),
                      TextSpan(
                        text: ' ${NotificationText.sentence(notification.type, body: notification.description) ?? notification.description ?? ""}',
                        style: TextStyle(
                          color: isUnread ? _colors.textPrimary : _colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _getNotificationIcon(notification),
            ],
          ),
          subtitle: Padding(
            padding: EdgeInsets.only(top: 4),
            child: Row(
              children: [
                // commentaire sur une vidéo du Cinéma : répondre sans quitter la page (19/12/2026)
                if (notification.type == 'CINEMA_COMMENT' || notification.type == 'CINEMA_REPLY')
                  GestureDetector(
                    onTap: () => _replyCinema(notification),
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(context.tr('Répondre'), style: TextStyle(color: _colors.info, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ),
                if (isCanalNotification)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    margin: EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: _colors.info.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.group, size: 12, color: _colors.info),
                        SizedBox(width: 2),
                        Text(
                          _l10n.notifChannelLabel,
                          style: TextStyle(
                            color: _colors.info,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (isFavorite)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    margin: EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: _colors.danger.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.favorite, size: 12, color: _colors.danger),
                        SizedBox(width: 2),
                        Text(
                          _l10n.notifFavoriteLabel,
                          style: TextStyle(
                            color: _colors.danger,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (isComment)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    margin: EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: _colors.info.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.comment, size: 12, color: _colors.info),
                        SizedBox(width: 2),
                        Text(
                          _l10n.notifCommentLabel,
                          style: TextStyle(
                            color: _colors.info,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                Text(
                  _formatDateTime(DateTime.fromMicrosecondsSinceEpoch(notification.createdAt!)),
                  style: TextStyle(
                    color: isUnread
                        ? (isFavorite
                        ? _colors.danger
                        : (isCanalNotification ? _colors.info : _colors.danger))
                        : _colors.textSecondary,
                    fontSize: 12,
                    fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
          trailing: _buildNotificationTrailing(notification, isUnread, getUnreadColor()),
        ),
      ),
    );
  }

  Widget _buildFilterChip(String type) {
    final isSelected = _selectedTypeFilter == type;
    final isDefault = _defaultTypes.contains(type);

    return FilterChip(
      label: Text(
        NotificationText.typeLabel(type),
        style: TextStyle(
          fontSize: 12,
          color: isSelected ? _colors.onAccent : (isDefault ? _colors.danger : _colors.textSecondary),
          fontWeight: isDefault ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _selectedTypeFilter = selected ? type : null;
          _loadInitialNotifications();
        });
      },
      backgroundColor: _colors.surface,
      selectedColor: isDefault ? _colors.danger : _colors.info,
      checkmarkColor: _colors.onAccent,
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
  }

  /// « Tout marquer comme vu » : tout apparaît vu IMMÉDIATEMENT (liste, compteurs, badge de l'accueil) ; le reste du travail se fait sur le serveur
  /// (fonction markAllNotificationsRead), la personne n'a pas besoin de rester sur la page. Si l'appel échoue (hors ligne), il est refait à la prochaine
  /// ouverture de cette page.
  Future<void> _markAllAsRead() async {
    final userId = _authProvider.loginUserData.id!;
    setState(() {
      for (final notif in _notifications) {
        notif.is_open = true;
      }
      for (final list in _groupSamples.values) {
        for (final notif in list) {
          notif.is_open = true;
        }
      }
      _serverUnreadByType = <String, int>{};
      _groupUnreadCounts.updateAll((key, value) => 0);
    });
    _authProvider.markNotificationsSeenLocally(userId);
    _showSuccessSnackBar(_l10n.notifAllMarkedAsRead);
    unawaited(_markAllOnServer(userId));
  }

  static const _pendingMarkKey = 'pending_mark_all_notifications';

  Future<void> _markAllOnServer(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      await ChatApi.markAllNotificationsRead();
      await prefs.remove('$_pendingMarkKey$userId');
    } catch (e) {
      printVm("Tout marquer comme vu (serveur) : $e — sera refait plus tard");
      await prefs.setBool('$_pendingMarkKey$userId', true);
    }
  }

  /// À l'ouverture : termine un « tout marquer comme vu » qui n'avait pas pu partir.
  Future<void> _retryPendingMarkAll() async {
    final userId = _authProvider.loginUserData.id;
    if (userId == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('$_pendingMarkKey$userId') == true) unawaited(_markAllOnServer(userId));
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _colors.danger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _colors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool isIn(List<String> list, String item) {
    return list.any((element) => element == item);
  }

  @override
  Widget build(BuildContext context) {
    _colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    _l10n = l10n;
    return Scaffold(
      backgroundColor: _colors.surface,
      appBar: AppBar(
        backgroundColor: _colors.surfaceVariant,
        elevation: 1,
        title: Text(
          l10n.notifTitle,
          style: TextStyle(
            color: _colors.textPrimary,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        actions: [
          if (_availableTypes.isNotEmpty)
            IconButton(
              onPressed: () {
                setState(() {
                  _showFilterMenu = !_showFilterMenu;
                });
              },
              icon: Icon(
                _showFilterMenu ? Icons.filter_alt_off : Icons.filter_alt,
                color: _selectedTypeFilter != null ? _colors.danger : _colors.textSecondary,
              ),
              tooltip: _l10n.notifFilterByType,
            ),
          if (_totalUnreadCount > 0 || _notifications.any((n) => !n.is_open!))
            IconButton(
              onPressed: _markAllAsRead,
              icon: Icon(Icons.done_all, color: _colors.danger),
              tooltip: l10n.notifMarkRead,
            ),
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsPage())),
            icon: Icon(Icons.tune_rounded, color: _colors.textSecondary),
            tooltip: context.tr('Préférences'),
          ),
        ],
      ),
      body: CenteredContent(
        maxWidth: AppLayout.isDesktop(context) ? 800 : AppLayout.maxFeedWidth,
        child: Column(
        children: [
          if (_showFilterMenu && _availableTypes.isNotEmpty)
            Container(
              height: 50,
              color: _colors.surface,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                itemCount: _availableTypes.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: FilterChip(
                        label: Text(
                          _l10n.notifAllLabel,
                          style: TextStyle(
                            fontSize: 12,
                            color: _selectedTypeFilter == null ? _colors.onAccent : _colors.textSecondary,
                          ),
                        ),
                        selected: _selectedTypeFilter == null,
                        onSelected: (selected) {
                          setState(() {
                            _selectedTypeFilter = null;
                            _loadInitialNotifications();
                          });
                        },
                        backgroundColor: _colors.surface,
                        selectedColor: _colors.danger,
                        checkmarkColor: _colors.onAccent,
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.only(right: 4),
                    child: _buildFilterChip(_availableTypes[index - 1]),
                  );
                },
              ),
            ),
          Expanded(
            child: _isLoading && _notifications.isEmpty
                ? ListView(children: [
              // Invitation à nous suivre (chaîne WhatsApp, Facebook, TikTok) : elle défile avec la page
              const SocialFollowCard(variant: SocialFollowVariant.end),
              Padding(padding: const EdgeInsets.only(top: 48), child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(_colors.danger),
                  ),
                  SizedBox(height: 16),
                  Text(
                    _l10n.notifLoadingNotifications,
                    style: TextStyle(
                      color: _colors.textSecondary,
                    ),
                  ),
                ],
              ),
            ))])
                : _loadError != null && _notifications.isEmpty
                ? ListView(children: [
              // Échec du chargement : message clair + « Réessayer » (jamais d'ancienne source de données)
              Padding(padding: const EdgeInsets.only(top: 64, left: 24, right: 24), child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 56, color: _colors.danger),
                    const SizedBox(height: 14),
                    Text(
                      _loadError!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _colors.textPrimary, fontSize: 15),
                    ),
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: _loadInitialNotifications,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Réessayer'),
                      style: ElevatedButton.styleFrom(backgroundColor: _colors.danger, foregroundColor: Colors.white),
                    ),
                  ],
                ),
              )),
              const SocialFollowCard(variant: SocialFollowVariant.end),
            ])
                : _notifications.isEmpty
                ? ListView(children: [
              const SocialFollowCard(variant: SocialFollowVariant.end),
              Padding(padding: const EdgeInsets.only(top: 48), child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off,
                    size: 80,
                    color: _colors.border,
                  ),
                  SizedBox(height: 16),
                  Text(
                    _l10n.notifNoNotification,
                    style: TextStyle(
                      color: _colors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _l10n.notifEmptyStateSubtitle,
                    style: TextStyle(
                      color: _colors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ))])
                : NotificationListener<ScrollNotification>(
              onNotification: (ScrollNotification scrollInfo) {
                if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
                  _loadMoreNotifications();
                }
                return false;
              },
              child: Column(
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    color: _colors.surface,
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _l10n.notifUnreadCount(_totalUnreadCount),
                            style: TextStyle(
                              color: _colors.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (_selectedTypeFilter != null)
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: _colors.danger.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _l10n.notifFilterLabel(NotificationText.typeLabel(_selectedTypeFilter ?? '')),
                              style: TextStyle(
                                color: _colors.danger,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 4),
                  Expanded(
                    child: ListView(
                      children: [
                        // Invitation à nous suivre (chaîne WhatsApp, Facebook, TikTok) : elle défile avec les notifications
                        const SocialFollowCard(variant: SocialFollowVariant.end),
                        ...() {
                          // Groupes avec contenu en premier (triés par plus récent),
                          // puis les groupes vides à la suite.
                          // On prend le max entre le batch global et les samples préchargés.
                          final groups = _groupTypes.keys.toList()
                            ..sort((a, b) {
                              int latestOf(String g) {
                                final fromBatch = _notifications
                                    .where((n) => _groupForType(n.type) == g)
                                    .fold<int>(0, (m, n) => (n.createdAt ?? 0) > m ? (n.createdAt ?? 0) : m);
                                final fromSamples = (_groupSamples[g] ?? [])
                                    .fold<int>(0, (m, n) => (n.createdAt ?? 0) > m ? (n.createdAt ?? 0) : m);
                                return fromBatch > fromSamples ? fromBatch : fromSamples;
                              }
                              final la = latestOf(a), lb = latestOf(b);
                              if (la == 0 && lb == 0) return 0;
                              if (la == 0) return 1;
                              if (lb == 0) return -1;
                              return lb.compareTo(la);
                            });
                          return groups;
                        }().map((group) {
                          // Notifications du groupe dans le batch global (60 dernières)
                          final batchItems = _notifications
                              .where((n) => _groupForType(n.type) == group)
                              .toList();
                          // Si le groupe n'a pas de résultat dans le batch, utiliser
                          // les 2 items préchargés par groupe (_groupSamples).
                          final items = batchItems.isNotEmpty
                              ? batchItems
                              : (_groupSamples[group] ?? []);
                          // Vrai compte non-lus depuis Firestore (query count), fallback local
                          final unread = _groupUnreadCounts.containsKey(group)
                              ? _groupUnreadCounts[group]!
                              : items.where((n) => !(n.is_open ?? false)).length;
                          final isOpen = _groupExpanded[group] ?? false;
                          // Groupe vraiment vide seulement si ni le batch ni les samples n'ont rien
                          final isEmpty = items.isEmpty;
                          return Column(
                            children: [
                              // ── En-tête groupe (toujours visible) ──
                              InkWell(
                                onTap: isEmpty
                                    ? null
                                    : () => setState(() => _groupExpanded[group] = !isOpen),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  color: isEmpty
                                      ? _colors.surface.withOpacity(0.6)
                                      : _colors.surface,
                                  child: Row(
                                    children: [
                                      Icon(
                                        _groupIcons[group] ?? Icons.notifications_outlined,
                                        size: 20,
                                        color: isEmpty ? _colors.textSecondary.withOpacity(0.4) : _colors.textSecondary,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          context.tr(group),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            color: isEmpty
                                                ? _colors.textPrimary.withOpacity(0.4)
                                                : _colors.textPrimary,
                                          ),
                                        ),
                                      ),
                                      if (unread > 0)
                                        Container(
                                          margin: const EdgeInsets.only(right: 8),
                                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: _colors.danger,
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                          child: Text(
                                            unread > 99 ? '99+' : '$unread',
                                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      if (isEmpty)
                                        Text(
                                          context.tr('Vide'),
                                          style: TextStyle(color: _colors.textSecondary.withOpacity(0.4), fontSize: 11),
                                        )
                                      else
                                        Icon(isOpen ? Icons.expand_less : Icons.expand_more, color: _colors.textSecondary, size: 20),
                                    ],
                                  ),
                                ),
                              ),
                              // ── Items du groupe (2 au départ, +5 à chaque "Voir plus") ──
                              if (isOpen && !isEmpty) ...[
                                ...() {
                                  final visible = _groupVisibleCount[group] ?? 2;
                                  return items.take(visible).map((n) => _buildNotificationItem(n));
                                }(),
                                // Bouton "Voir plus" si des items restent à afficher
                                Builder(builder: (ctx) {
                                  final visible = _groupVisibleCount[group] ?? 2;
                                  final remaining = items.length - visible;
                                  if (remaining <= 0 && !_hasMore) return const SizedBox.shrink();
                                  if (remaining <= 0 && _hasMore) {
                                    return _isLoadingMore
                                        ? const Padding(
                                            padding: EdgeInsets.symmetric(vertical: 8),
                                            child: Center(child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))),
                                          )
                                        : Padding(
                                            padding: const EdgeInsets.symmetric(vertical: 4),
                                            child: TextButton.icon(
                                              onPressed: () async {
                                                await _loadMoreNotifications();
                                                if (mounted) setState(() => _groupVisibleCount[group] = visible + 5);
                                              },
                                              icon: const Icon(Icons.expand_more, size: 16),
                                              label: const Text('Voir plus'),
                                              style: TextButton.styleFrom(foregroundColor: _colors.textSecondary),
                                            ),
                                          );
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: TextButton.icon(
                                      onPressed: () => setState(() => _groupVisibleCount[group] = visible + 5),
                                      icon: const Icon(Icons.expand_more, size: 16),
                                      label: Text('Voir plus ($remaining)'),
                                      style: TextButton.styleFrom(foregroundColor: _colors.textSecondary),
                                    ),
                                  );
                                }),
                              ],
                              const Divider(height: 1),
                            ],
                          );
                        }),
                        // Chargement de plus
                        if (_hasMore)
                          _isLoadingMore
                              ? Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(_colors.danger))),
                                )
                              : const SizedBox.shrink(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }

  List<Widget> _buildTypeCounts() {
    Map<String, int> counts = {};
    for (var notif in _notifications) {
      final type = notif.type ?? 'AUTRE';
      counts[type] = (counts[type] ?? 0) + 1;
    }

    return counts.entries.map((entry) {
      return Padding(
        padding: EdgeInsets.only(left: 8),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: _defaultTypes.contains(entry.key) ? _colors.danger.withOpacity(0.1) : _colors.textSecondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '${entry.key}: ${entry.value}',
            style: TextStyle(
              color: _defaultTypes.contains(entry.key) ? _colors.danger : _colors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    }).toList();
  }
}
//
// class MesNotification extends StatefulWidget {
//   const MesNotification({super.key});
//
//   @override
//   State<MesNotification> createState() => _MesNotificationState();
// }
//
// class _MesNotificationState extends State<MesNotification> {
//   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
//   final List<NotificationData> _notifications = [];
//   final Map<String, UserData> _userCache = {};
//   final Map<String, Canal> _canalCache = {};
//   bool _isLoading = false;
//   bool _isLoadingMore = false;
//   bool _hasMore = true;
//   bool _isHandlingNotification = false;
//   DocumentSnapshot? _lastDocument;
//   final int _pageSize = 20;
//
//   late UserAuthProvider _authProvider;
//   late PostProvider _postProvider;
//
//   @override
//   void initState() {
//     super.initState();
//     _authProvider = Provider.of<UserAuthProvider>(context, listen: false);
//     _postProvider = Provider.of<PostProvider>(context, listen: false);
//     _loadInitialNotifications();
//   }
//
//   Future<void> _loadInitialNotifications() async {
//     if (_isLoading) return;
//
//     setState(() {
//       _isLoading = true;
//       _notifications.clear();
//     });
//
//     try {
//       await _loadNotificationsBatch();
//     } catch (e) {
//       printVm("Erreur chargement notifications: $e");
//       _showErrorSnackBar(_l10n.notifErrorLoadingNotifications);
//     } finally {
//       setState(() {
//         _isLoading = false;
//       });
//     }
//   }
//
//   Future<void> _loadMoreNotifications() async {
//     if (_isLoadingMore || !_hasMore) return;
//
//     setState(() {
//       _isLoadingMore = true;
//     });
//
//     try {
//       await _loadNotificationsBatch();
//     } catch (e) {
//       printVm("Erreur chargement plus: $e");
//     } finally {
//       setState(() {
//         _isLoadingMore = false;
//       });
//     }
//   }
//
//   Future<void> _loadNotificationsBatch() async {
//     Query query = _firestore
//         .collection('Notifications')
//         .where("receiver_id", isEqualTo: _authProvider.loginUserData.id!)
//         .orderBy('created_at', descending: true)
//         .limit(_pageSize);
//
//     if (_lastDocument != null) {
//       query = query.startAfterDocument(_lastDocument!);
//     }
//
//     final snapshot = await query.getM('mes_notifications.dart:1739');
//
//     if (snapshot.docs.isEmpty) {
//       setState(() {
//         _hasMore = false;
//       });
//       return;
//     }
//
//     _lastDocument = snapshot.docs.last;
//
//     for (var doc in snapshot.docs) {
//       final notification = NotificationData.fromJson(doc.data() as Map<String, dynamic>);
//
//       // Marquer comme lu si nécessaire
//       if (!isIn(notification.users_id_view!, _authProvider.loginUserData.id!)) {
//         notification.users_id_view!.add(_authProvider.loginUserData.id!);
//         await _firestore.collection('Notifications').doc(notification.id).update(notification.toJson());
//       }
//
//       _notifications.add(notification);
//
//       // Charger les données utilisateur OU canal en arrière-plan
//       if (notification.canal_id != null && notification.canal_id!.isNotEmpty) {
//         // C'est une notification d'un canal
//         _loadCanalData(notification.canal_id!);
//       } else {
//         // C'est une notification d'un utilisateur
//         _loadUserData(notification.user_id!);
//       }
//     }
//
//     setState(() {});
//   }
//
//   Future<void> _loadUserData(String userId) async {
//     if (_userCache.containsKey(userId)) return;
//
//     try {
//       final userSnapshot = await _firestore
//           .collection('Users')
//           .where("id", isEqualTo: userId)
//           .limit(1)
//           .getM('mes_notifications.dart:1782');
//
//       if (userSnapshot.docs.isNotEmpty) {
//         final userData = UserData.fromJson(userSnapshot.docs.first.data() as Map<String, dynamic>);
//         _userCache[userId] = userData;
//
//         // Mettre à jour les notifications avec les données utilisateur
//         for (var notif in _notifications) {
//           if (notif.user_id == userId && notif.canal_id == null) {
//             notif.userData = userData;
//           }
//         }
//         setState(() {});
//       }
//     } catch (e) {
//       printVm("Erreur chargement user $userId: $e");
//     }
//   }
//
//   Future<void> _loadCanalData(String canalId) async {
//     if (_canalCache.containsKey(canalId)) return;
//
//     try {
//       final canalSnapshot = await _firestore
//           .collection('Canaux')
//           .where("id", isEqualTo: canalId)
//           .limit(1)
//           .getM('mes_notifications.dart:1809');
//
//       if (canalSnapshot.docs.isNotEmpty) {
//         final canalData = Canal.fromJson(canalSnapshot.docs.first.data() as Map<String, dynamic>);
//         _canalCache[canalId] = canalData;
//
//         setState(() {});
//       }
//     } catch (e) {
//       printVm("Erreur chargement canal $canalId: $e");
//     }
//   }
//
//   Widget _getNotificationIcon(NotificationData notification) {
//     const double iconSize = 20.0;
//
//     switch (notification.type) {
//       case 'MESSAGE':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.red.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.message, color: Colors.red, size: iconSize),
//         );
//       case 'POST':
//       case 'NEWPOST':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.red.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.post_add, color: Colors.red, size: iconSize),
//         );
//       case 'INVITATION':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.yellow.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.person_add, color: Colors.yellow, size: iconSize),
//         );
//       case 'ARTICLE':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.blue.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.shopping_bag, color: Colors.blue, size: iconSize),
//         );
//       case 'SERVICE':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.green.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.handyman, color: Colors.green, size: iconSize),
//         );
//       case 'CHALLENGE':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.orange.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.emoji_events, color: Colors.orange, size: iconSize),
//         );
//       case 'ACCEPTINVITATION':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.purple.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.people, color: Colors.purple, size: iconSize),
//         );
//
//
//       case 'PARRAINAGE':
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.teal.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.attach_money, color: Colors.teal, size: iconSize),
//         );
//       default:
//         return Container(
//           padding: EdgeInsets.all(6),
//           decoration: BoxDecoration(
//             color: Colors.grey.withOpacity(0.1),
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.notifications, color: Colors.grey, size: iconSize),
//         );
//     }
//   }
//
//   String _formatDateTime(DateTime dateTime) {
//     final now = DateTime.now();
//     final difference = now.difference(dateTime);
//
//     if (difference.inDays < 1) {
//       if (difference.inHours < 1) {
//         if (difference.inMinutes < 1) {
//           return "À l'instant";
//         } else {
//           return "Il y a ${difference.inMinutes} min";
//         }
//       } else {
//         return "Il y a ${difference.inHours} h";
//       }
//     } else if (difference.inDays < 7) {
//       return "Il y a ${difference.inDays} j";
//     } else {
//       return DateFormat('dd/MM/yy').format(dateTime);
//     }
//   }
//
//   void _showUserProfile(String userId) {
//     final user = _userCache[userId];
//     if (user != null) {
//       double w = MediaQuery.of(context).size.width;
//       double h = MediaQuery.of(context).size.height;
//       showUserDetailsModalDialog(user, w, h, context);
//     }
//   }
//
//   void _navigateToCanal(String canalId) {
//     final canal = _canalCache[canalId];
//     if (canal != null) {
//       // Naviguer vers la page du canal
//       Navigator.push(
//         context,
//         MaterialPageRoute(
//           builder: (context) => CanalDetails(canal: canal),
//         ),
//       );
//     } else {
//       _showErrorSnackBar(_l10n.notifChannelNotFound);
//     }
//   }
//
//   Future<void> _handleNotificationTap(NotificationData notification) async {
//     if (_isHandlingNotification) return;
//
//     setState(() {
//       _isHandlingNotification = true;
//     });
//
//     // Afficher l'indicateur de chargement
//     _showLoadingOverlay();
//
//     try {
//       // Marquer comme lu dans Firestore
//       if (!notification.is_open!) {
//         await _firestore.collection('Notifications').doc(notification.id).update({
//           'is_open': true,
//           'users_id_view': FieldValue.arrayUnion([_authProvider.loginUserData.id!])
//         });
//
//         // Mettre à jour localement
//         setState(() {
//           notification.is_open = true;
//         });
//       }
//
//       // Naviguer vers la cible - SANS fermer le loading ici
//       await _navigateToNotificationTarget(notification);
//
//     } catch (e) {
//       printVm("Erreur traitement notification: $e");
//       _showErrorSnackBar("Erreur lors de l'ouverture");
//       _hideLoadingOverlay();
//       setState(() {
//         _isHandlingNotification = false;
//       });
//     }
//   }
//
//   void _showLoadingOverlay() {
//     showDialog(
//       context: context,
//       barrierDismissible: false,
//       builder: (BuildContext context) {
//         return PopScope(
//           canPop: false,
//           child: Dialog(
//             backgroundColor: Colors.transparent,
//             elevation: 0,
//             child: Container(
//               padding: EdgeInsets.all(20),
//               decoration: BoxDecoration(
//                 color: Colors.black.withOpacity(0.8),
//                 borderRadius: BorderRadius.circular(15),
//               ),
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   CircularProgressIndicator(
//                     valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
//                   ),
//                   SizedBox(height: 16),
//                   Text(
//                     'Chargement...',
//                     style: TextStyle(
//                       color: Colors.white,
//                       fontSize: 16,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         );
//       },
//     );
//   }
//
//   void _hideLoadingOverlay() {
//     Navigator.of(context, rootNavigator: true).pop();
//   }
//
//   Future<void> _navigateToNotificationTarget(NotificationData notification) async {
//     try {
//       switch (notification.type) {
//         case 'MESSAGE':
//           await _handlePostNotification(notification);
//           break;
//         case 'POST':
//           await _handlePostNotification(notification);
//           break;
//         case 'NEWPOST':
//           await _handlePostNotification(notification);
//           break;
//         case 'INVITATION':
//           _hideLoadingOverlay();
//           Navigator.push(context, MaterialPageRoute(
//             builder: (context) => MesInvitationsPage(context: context),
//           )).then((_) {
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           });
//           break;
//         case 'ARTICLE':
//           _hideLoadingOverlay();
//           Navigator.push(context, MaterialPageRoute(
//             builder: (context) => ProduitDetail(productId: notification.post_id!),
//           )).then((_) {
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           });
//           break;
//         case 'SERVICE':
//           await _handleServiceNotification(notification);
//           break;
//         case 'ACCEPTINVITATION':
//           _hideLoadingOverlay();
//           Navigator.push(context, MaterialPageRoute(
//             builder: (context) => MesAmis(context: context),
//           )).then((_) {
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           });
//           break;
//         case 'PARRAINAGE':
//           _hideLoadingOverlay();
//           Navigator.push(context, MaterialPageRoute(
//             builder: (context) => MonetisationPage(),
//           )).then((_) {
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           });
//           break;
//         default:
//           _hideLoadingOverlay();
//           setState(() {
//             _isHandlingNotification = false;
//           });
//           break;
//       }
//     } catch (e) {
//       _hideLoadingOverlay();
//       printVm("Erreur navigation: $e");
//       _showErrorSnackBar("Erreur lors de l'ouverture");
//       setState(() {
//         _isHandlingNotification = false;
//       });
//     }
//   }
//
//   Future<void> _handlePostNotification(NotificationData notification) async {
//     printVm("notification data : ${notification.toJson()}");
//     try {
//       switch (notification.post_data_type) {
//         case "VIDEO":
//           final videos = await _postProvider.getPostsVideosById(notification.post_id!);
//           if (videos.isNotEmpty) {
//             _hideLoadingOverlay();
//             Navigator.push(context, MaterialPageRoute(
//               builder: (context) => OnlyPostVideo(videos: videos),
//             )).then((_) {
//               setState(() {
//                 _isHandlingNotification = false;
//               });
//             });
//           } else {
//             _hideLoadingOverlay();
//             _showErrorSnackBar(_l10n.notifVideoNotFound);
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           }
//           break;
//         case "IMAGE":
//         case "TEXT":
//           final posts = await _postProvider.getPostsImagesById(notification.post_id!);
//           if (posts.isNotEmpty) {
//             _hideLoadingOverlay();
//             Navigator.push(context, MaterialPageRoute(
//               builder: (context) => DetailsPost(post: posts.first),
//             )).then((_) {
//               setState(() {
//                 _isHandlingNotification = false;
//               });
//             });
//           } else {
//             _hideLoadingOverlay();
//             _showErrorSnackBar("Publication non trouvée");
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           }
//           break;
//         case 'COMMENT':
//           final posts = await _postProvider.getPostsImagesById(notification.post_id!);
//           if (posts.isNotEmpty) {
//             _hideLoadingOverlay();
//             Navigator.push(context, MaterialPageRoute(
//               builder: (context) => PostComments(post: posts.first),
//             )).then((_) {
//               setState(() {
//                 _isHandlingNotification = false;
//               });
//             });
//           } else {
//             _hideLoadingOverlay();
//             _showErrorSnackBar("Publication non trouvée");
//             setState(() {
//               _isHandlingNotification = false;
//             });
//           }
//           break;
//         default:
//           _hideLoadingOverlay();
//           setState(() {
//             _isHandlingNotification = false;
//           });
//           break;
//       }
//     } catch (e) {
//       _hideLoadingOverlay();
//       printVm("Erreur post notification: $e");
//       _showErrorSnackBar(_l10n.notifErrorLoadingPost);
//       setState(() {
//         _isHandlingNotification = false;
//       });
//     }
//   }
//
//   Future<void> _handleServiceNotification(NotificationData notification) async {
//     try {
//       final services = await _postProvider.getUserServiceById(notification.post_id!);
//       if (services.isNotEmpty) {
//         final service = services.first;
//         service.vues = (service.vues ?? 0) + 1;
//
//         if (!isIn(service.usersViewId!, _authProvider.loginUserData.id!)) {
//           service.usersViewId!.add(_authProvider.loginUserData.id!);
//         }
//
//         await _postProvider.updateUserService(service, context);
//
//         _hideLoadingOverlay();
//         Navigator.push(context, MaterialPageRoute(
//           builder: (context) => DetailUserServicePage(data: service),
//         )).then((_) {
//           setState(() {
//             _isHandlingNotification = false;
//           });
//         });
//       } else {
//         _hideLoadingOverlay();
//         _showErrorSnackBar(_l10n.notifServiceNotFound);
//         setState(() {
//           _isHandlingNotification = false;
//         });
//       }
//     } catch (e) {
//       _hideLoadingOverlay();
//       printVm("Erreur service notification: $e");
//       _showErrorSnackBar(_l10n.notifErrorLoadingService);
//       setState(() {
//         _isHandlingNotification = false;
//       });
//     }
//   }
//
//   Widget _buildProfileAvatar(NotificationData notification) {
//     final isUnread = !notification.is_open!;
//
//     // Vérifier si c'est une notification d'un canal
//     if (notification.canal_id != null && notification.canal_id!.isNotEmpty) {
//       final canal = _canalCache[notification.canal_id];
//
//       return GestureDetector(
//         onTap: () {
//           if (canal != null) {
//             _navigateToCanal(notification.canal_id!);
//           }
//         },
//         child: Stack(
//           children: [
//             Container(
//               width: 50,
//               height: 50,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 border: Border.all(
//                   color: isUnread ? Colors.red : Colors.blue.shade300,
//                   width: isUnread ? 2 : 1,
//                 ),
//               ),
//               child: CircleAvatar(
//                 radius: 22,
//                 backgroundColor: Colors.blue.shade50,
//                 backgroundImage: canal?.urlImage != null && canal!.urlImage!.isNotEmpty
//                     ? NetworkImage(canal.urlImage!)
//                     : null,
//                 child: canal?.urlImage == null || canal!.urlImage!.isEmpty
//                     ? Icon(Icons.group, color: Colors.blue)
//                     : null,
//               ),
//             ),
//             if (canal?.isVerify ?? false)
//               Positioned(
//                 bottom: 0,
//                 right: 0,
//                 child: Container(
//                   padding: EdgeInsets.all(2),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     shape: BoxShape.circle,
//                     border: Border.all(color: Colors.blue.shade300),
//                   ),
//                   child: Icon(
//                     Icons.verified,
//                     color: Colors.blue,
//                     size: 14,
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       );
//     } else {
//       // C'est une notification d'un utilisateur
//       final user = _userCache[notification.user_id];
//
//       return GestureDetector(
//         onTap: () {
//           if (user != null) {
//             _showUserProfile(notification.user_id!);
//           }
//         },
//         child: Stack(
//           children: [
//             Container(
//               width: 50,
//               height: 50,
//               decoration: BoxDecoration(
//                 shape: BoxShape.circle,
//                 border: Border.all(
//                   color: isUnread ? Colors.red : Colors.grey.shade300,
//                   width: isUnread ? 2 : 1,
//                 ),
//               ),
//               child: CircleAvatar(
//                 radius: 22,
//                 backgroundColor: Colors.grey.shade300,
//                 backgroundImage: user?.imageUrl != null && user!.imageUrl!.isNotEmpty
//                     ? NetworkImage(user.imageUrl!)
//                     : null,
//                 child: user?.imageUrl == null || user!.imageUrl!.isEmpty
//                     ? Icon(Icons.person, color: Colors.grey)
//                     : null,
//               ),
//             ),
//             if (user?.isVerify ?? false)
//               Positioned(
//                 bottom: 0,
//                 right: 0,
//                 child: Container(
//                   padding: EdgeInsets.all(2),
//                   decoration: BoxDecoration(
//                     color: Colors.white,
//                     shape: BoxShape.circle,
//                     border: Border.all(color: Colors.grey.shade300),
//                   ),
//                   child: Icon(
//                     Icons.verified,
//                     color: Colors.blue,
//                     size: 14,
//                   ),
//                 ),
//               ),
//           ],
//         ),
//       );
//     }
//   }
//
//   String _getSenderName(NotificationData notification) {
//     // Vérifier si c'est une notification d'un canal
//     if (notification.canal_id != null && notification.canal_id!.isNotEmpty) {
//       final canal = _canalCache[notification.canal_id];
//       return canal?.titre ?? 'Canal';
//     } else {
//       // C'est une notification d'un utilisateur
//       final user = _userCache[notification.user_id];
//       return user?.prenom ?? 'Utilisateur';
//     }
//   }
//
//   Widget _buildNotificationItem(NotificationData notification) {
//     final isUnread = !notification.is_open!;
//     final senderName = _getSenderName(notification);
//
//     // Déterminer si c'est une notification de canal
//     final isCanalNotification = notification.canal_id != null && notification.canal_id!.isNotEmpty;
//
//     return Container(
//       decoration: BoxDecoration(
//         color: isUnread
//             ? (isCanalNotification ? Colors.blue.withOpacity(0.08) : Colors.red.withOpacity(0.08))
//             : Colors.transparent,
//         border: isUnread
//             ? Border.all(
//             color: isCanalNotification ? Colors.blue.withOpacity(0.2) : Colors.red.withOpacity(0.2),
//             width: 1
//         )
//             : null,
//         borderRadius: BorderRadius.circular(12),
//       ),
//       margin: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
//       child: Material(
//         color: Colors.transparent,
//         child: ListTile(
//           onTap: () => _handleNotificationTap(notification),
//           leading: _buildProfileAvatar(notification),
//           title: Row(
//             children: [
//               Expanded(
//                 child: RichText(
//                   text: TextSpan(
//                     style: TextStyle(
//                       color: Colors.black,
//                       fontSize: 14,
//                       fontWeight: FontWeight.w500,
//                     ),
//                     children: [
//                       TextSpan(
//                         text: senderName,
//                         style: TextStyle(
//                           fontWeight: FontWeight.bold,
//                           color: isUnread
//                               ? (isCanalNotification ? Colors.blue : Colors.red)
//                               : Colors.black,
//                         ),
//                       ),
//                       TextSpan(
//                         text: ' ${notification.description}',
//                         style: TextStyle(
//                           color: isUnread ? Colors.black87 : Colors.black54,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//               _getNotificationIcon(notification),
//             ],
//           ),
//           subtitle: Padding(
//             padding: EdgeInsets.only(top: 4),
//             child: Row(
//               children: [
//                 if (isCanalNotification)
//                   Container(
//                     padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
//                     margin: EdgeInsets.only(right: 6),
//                     decoration: BoxDecoration(
//                       color: Colors.blue.withOpacity(0.1),
//                       borderRadius: BorderRadius.circular(10),
//                     ),
//                     child: Row(
//                       mainAxisSize: MainAxisSize.min,
//                       children: [
//                         Icon(Icons.group, size: 12, color: Colors.blue),
//                         SizedBox(width: 2),
//                         Text(
//                           'Canal',
//                           style: TextStyle(
//                             color: Colors.blue,
//                             fontSize: 10,
//                             fontWeight: FontWeight.bold,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ),
//                 Text(
//                   _formatDateTime(DateTime.fromMicrosecondsSinceEpoch(notification.createdAt!)),
//                   style: TextStyle(
//                     color: isUnread
//                         ? (isCanalNotification ? Colors.blue.shade600 : Colors.red.shade600)
//                         : Colors.grey.shade600,
//                     fontSize: 12,
//                     fontWeight: isUnread ? FontWeight.w600 : FontWeight.normal,
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           trailing: isUnread
//               ? Container(
//             width: 10,
//             height: 10,
//             decoration: BoxDecoration(
//               color: isCanalNotification ? Colors.blue : Colors.red,
//               shape: BoxShape.circle,
//               boxShadow: [
//                 BoxShadow(
//                   color: (isCanalNotification ? Colors.blue : Colors.red).withOpacity(0.5),
//                   blurRadius: 4,
//                   spreadRadius: 1,
//                 ),
//               ],
//             ),
//           )
//               : null,
//         ),
//       ),
//     );
//   }
//
//   Future<void> _markAllAsRead() async {
//     try {
//       final batch = _firestore.batch();
//       for (var notif in _notifications.where((n) => !n.is_open!)) {
//         batch.update(_firestore.collection('Notifications').doc(notif.id), {
//           'is_open': true,
//           'users_id_view': FieldValue.arrayUnion([_authProvider.loginUserData.id!])
//         });
//       }
//       await batch.commit();
//
//       setState(() {
//         for (var notif in _notifications) {
//           notif.is_open = true;
//         }
//       });
//
//       _showSuccessSnackBar("Toutes les notifications sont marquées comme lues");
//     } catch (e) {
//       printVm("Erreur marquer tout comme lu: $e");
//       _showErrorSnackBar("Erreur lors du marquage comme lu");
//     }
//   }
//
//   void _showErrorSnackBar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.red,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }
//
//   void _showSuccessSnackBar(String message) {
//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(
//         content: Text(message),
//         backgroundColor: Colors.green,
//         behavior: SnackBarBehavior.floating,
//       ),
//     );
//   }
//
//   bool isIn(List<String> list, String item) {
//     return list.any((element) => element == item);
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         elevation: 1,
//         title: Text(
//           'Notifications',
//           style: TextStyle(
//             color: Colors.black,
//             fontWeight: FontWeight.bold,
//             fontSize: 20,
//           ),
//         ),
//         actions: [
//           if (_notifications.any((n) => !n.is_open!))
//             IconButton(
//               onPressed: _markAllAsRead,
//               icon: Icon(Icons.done_all, color: Colors.red),
//               tooltip: 'Tout marquer comme lu',
//             ),
//         ],
//       ),
//       body: _isLoading && _notifications.isEmpty
//           ? Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             CircularProgressIndicator(
//               valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
//             ),
//             SizedBox(height: 16),
//             Text(
//               'Chargement des notifications...',
//               style: TextStyle(
//                 color: Colors.grey.shade600,
//               ),
//             ),
//           ],
//         ),
//       )
//           : _notifications.isEmpty
//           ? Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             Icon(
//               Icons.notifications_off,
//               size: 80,
//               color: Colors.grey.shade300,
//             ),
//             SizedBox(height: 16),
//             Text(
//               'Aucune notification',
//               style: TextStyle(
//                 color: Colors.grey.shade600,
//                 fontSize: 16,
//               ),
//             ),
//             SizedBox(height: 8),
//             Text(
//               'Vous serez notifié des nouvelles activités',
//               style: TextStyle(
//                 color: Colors.grey.shade500,
//                 fontSize: 14,
//               ),
//             ),
//           ],
//         ),
//       )
//           : NotificationListener<ScrollNotification>(
//         onNotification: (ScrollNotification scrollInfo) {
//           if (scrollInfo.metrics.pixels == scrollInfo.metrics.maxScrollExtent) {
//             _loadMoreNotifications();
//           }
//           return false;
//         },
//         child: Column(
//           children: [
//             Container(
//               padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               color: Colors.white,
//               child: Row(
//                 children: [
//                   Text(
//                     '${_notifications.where((n) => !n.is_open!).length} non lue(s)',
//                     style: TextStyle(
//                       color: Colors.red,
//                       fontWeight: FontWeight.w600,
//                       fontSize: 14,
//                     ),
//                   ),
//                   Spacer(),
//                   if (_notifications.any((n) => n.canal_id != null && n.canal_id!.isNotEmpty))
//                     Container(
//                       padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
//                       decoration: BoxDecoration(
//                         color: Colors.blue.withOpacity(0.1),
//                         borderRadius: BorderRadius.circular(10),
//                       ),
//                       child: Text(
//                         '${_notifications.where((n) => n.canal_id != null && n.canal_id!.isNotEmpty).length} canal(s)',
//                         style: TextStyle(
//                           color: Colors.blue,
//                           fontSize: 12,
//                           fontWeight: FontWeight.bold,
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//             ),
//             SizedBox(height: 4),
//             Expanded(
//               child: ListView.separated(
//                 itemCount: _notifications.length + (_hasMore ? 1 : 0),
//                 separatorBuilder: (context, index) => SizedBox(height: 4),
//                 itemBuilder: (context, index) {
//                   if (index == _notifications.length) {
//                     return _isLoadingMore
//                         ? Padding(
//                       padding: EdgeInsets.all(16),
//                       child: Center(
//                         child: CircularProgressIndicator(
//                           valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
//                         ),
//                       ),
//                     )
//                         : SizedBox.shrink();
//                   }
//                   return _buildNotificationItem(_notifications[index]);
//                 },
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
