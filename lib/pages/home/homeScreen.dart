import 'package:afrotok/services/greeting_service.dart';
import 'package:afrotok/pages/postComments.dart' show openCommentThread;
import '../admin/moderation_reports_page.dart';
import '../cinema/cinema_home_page.dart';
import 'package:afrotok/pages/consultation/consultation_pages.dart';
import 'package:afrotok/pages/create/create_menu_sheet.dart';
import '../share/share_earn_page.dart';
import '../offerwall/offerwall_tasks_page.dart';
import '../liveshop/live_shop_orders_page.dart';
import '../liveshop/live_shop_admin_page.dart';
import '../liveshop/shopping_live_launcher.dart';
import '../../services/api/live_shop_api.dart';
import 'package:afrotok/services/read_meter.dart';
import '../news/news_detail_page.dart';
import '../coins/card_coin_page.dart';
import 'package:afrotok/pages/cards/card_events.dart';
import 'package:afrotok/widgets/pseudo_tag.dart';
import 'package:afrotok/utils/responsive_sheet.dart';
import 'package:afrotok/utils/platform_guard.dart';
import 'package:afrotok/services/apple_iap_service.dart';
import 'package:afrotok/services/block_service.dart';
import 'dart:async';
import 'dart:math';
import 'dart:ui';
import 'package:afrotok/services/linkService.dart';
import 'package:afrotok/services/nav_cache_service.dart';
import 'package:afrotok/services/new_content_bus.dart';
import 'package:afrotok/utils/external_links.dart';
import '../user/otherUser/otherUser.dart';
import '../search/creator_canal_search_page.dart';
import 'package:afrotok/pages/canaux/listCanal.dart';
import 'package:afrotok/pages/canaux/detailsCanal.dart';
import 'package:afrotok/pages/weekly_top/weekly_top_posts_page.dart';
import 'package:afrotok/pages/weekly_top/weekly_top_commentators_page.dart';
import 'package:afrotok/pages/weekly_top/weekly_top_creators_page.dart';
import 'package:afrotok/ads/rewards_service.dart';
import 'package:afrotok/ads/admob_native_pool.dart';
import 'package:afrotok/pages/rewards/rewards_page.dart';
import 'package:afrotok/pages/quiz/quiz_home_page.dart';
import 'package:afrotok/pages/etude/etude_home_page.dart';
import 'package:afrotok/pages/contes/contes_home_page.dart';
import 'package:afrotok/pages/LiveAgora/create_live_page.dart';
import 'package:afrotok/pages/canaux/newCanal.dart';
import 'package:afrotok/pages/chat/group/create_group_page.dart';
import 'package:afrotok/pages/studio/artist_marketplace.dart';
import 'package:afrotok/pages/music/music_page.dart';
import 'package:afrotok/pages/quiz/quiz_etude_hub_page.dart';
import 'package:afrotok/pages/news/news_journal_page.dart';
import 'package:afrotok/pages/regles_confidentialite_page.dart';
import 'package:afrotok/pages/chronique/mychroniquepage.dart';
import 'package:afrotok/pages/classements/userClassement.dart';

import 'package:afrotok/pages/home/homeLooks.dart';

import 'package:afrotok/pages/home/listTopModal.dart';

import 'package:flutter/foundation.dart';

import 'package:afrotok/pages/liveshop/orders_todo.dart';
import 'package:flutter/material.dart';
import 'package:afrotok/providers/postProvider.dart';
import 'package:afrotok/services/api/canaux_api.dart';
import 'package:afrotok/services/api/users_api.dart';
import 'package:afrotok/services/api/users_mapper.dart';
import 'package:afrotok/services/api/chat_api.dart';
import 'package:afrotok/services/api/pub_feed_api.dart';
import 'package:afrolook_api_client/afrolook_api_client.dart' show ApiException;
import 'package:afrotok/services/api/chat_mapper.dart';
import 'package:afrotok/services/api/lives_mapper.dart';
import 'package:afrotok/constant/logo.dart';
import 'package:afrotok/constant/sizeText.dart';
import 'package:afrotok/models/model_data.dart';
import 'package:afrotok/providers/userProvider.dart';
import 'package:badges/badges.dart' as badges;
import 'package:flutter/services.dart';
import 'package:flutter_vector_icons/flutter_vector_icons.dart';
import 'package:intl/intl.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:popup_menu_plus/popup_menu_plus.dart';
import 'package:provider/provider.dart';
import 'package:random_color/random_color.dart';
import 'package:share_plus/share_plus.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:upgrader/upgrader.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:workmanager/workmanager.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart' show ShorebirdUpdater;
import '../../constant/custom_theme.dart';
import '../../providers/chroniqueProvider.dart';
import '../../providers/contenuPayantProvider.dart';
import '../../services/daily_modal_service.dart';
import '../../services/inactiveUserReminderHelperService.dart';
import '../../services/navigation_service.dart';
import '../../services/postService/mixed_feed_service.dart';
import '../../services/sessions/session_checker_service.dart';
import '../../services/sessions/session_service.dart';
import '../../services/utils/abonnement_utils.dart';
import '../../widgets/user_badge_widget.dart';
import '../../widgets/notification_toast_widget.dart';
import '../LiveAgora/livesAgora.dart';
import '../LiveAgora/mesLives.dart';
import '../UserServices/listUserService.dart';
import '../UserServices/presence_en_ligne.dart';
import '../afroshop/marketPlace/acceuil/home_afroshop.dart';

import '../chat/myChat.dart';
import '../chronique/chroniquedetails.dart';
import '../chronique/chroniquehome.dart';
import '../component/showUserDetails.dart';
import '../../constant/textCustom.dart';
import '../../models/chatmodels/message.dart';
import '../../providers/afroshop/authAfroshopProvider.dart';
import '../../providers/afroshop/categorie_produits_provider.dart';
import '../../providers/authProvider.dart';

import '../component/consoleWidget.dart';
import '../contenuPayant/TableauDeBord.dart';

import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../contenuPayant/content_detail_page.dart';
import '../contenuPayant/profileScreenContent.dart';
import '../mes_notifications.dart';
import '../postDetails.dart';
import '../postDetailsVideo.dart';
import '../post_video_format_tel_details.dart';
import '../feed/unified_feed_page.dart';
import '../../services/feed/feed_repository.dart' show FeedType;
import '../splashChargement.dart';
import '../user/amis/addListAmis.dart';
import '../user/amis/ami.dart';
import '../user/amis/pageMesInvitations.dart';
import '../user/inviteAmis.dart';
import '../user/monetisation.dart';
import '../intro/tutos/tuto_scene_card.dart';
import '../user/account_deletion_page.dart';
import '../coins/coin_recharge_screen.dart';
import '../user/UserRetrait/userRetraitForm.dart';
import '../../utils/tx_amount.dart';
import '../userPosts/favorites_posts.dart';
import '../vibe/vibesPage.dart';
import '../widgetGlobal.dart';
import 'HomePostType.dart';
import 'homeSportPost.dart';
import '../defi/defi_discover_page.dart';
import '../../services/viral_service.dart';
import '../../widgets/viral_widgets.dart';
import '../viral/viral_page.dart';
import '../recent/recent_posts_view.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../theme/app_colors.dart';
import '../../theme/theme_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/sound_provider.dart';
import '../../providers/gold_groups_provider.dart';
import 'HomeConstPost.dart';
import '../../l10n/app_localizations.dart';
import '../../services/migrations/unread_reset_migration.dart';
import '../../layout/responsive_layout.dart';
import '../LiveAgora/live_list_page.dart';
import '../LiveAgora/livePage.dart';
import '../user/conversation/listUserConv.dart';
import '../../l10n/tr.dart';
import '../../widgets/share_app_sheet.dart';
import '../../services/google_play_iap_service.dart';
import '../../services/currency_service.dart';
import '../cinema/cinema_channel_page.dart';
import '../cinema/cinema_creator_page.dart';
import '../cinema/cinema_title_page.dart';
import '../cinema/cinema_player_page.dart';
import '../../widgets/share_promo_sheet.dart';

class MyHomePage extends StatefulWidget {

  final String title;
   bool isOpenLink;
   final MixedFeedService? preloadedFeedService; // 🔥 NOUVEAU
  final DestinationData? initialDestination;

  MyHomePage({
     super.key,
     required this.title,
     this.isOpenLink = false,
     this.preloadedFeedService, // 🔥 NOUVEAU
     this.initialDestination, // 🔥 NOUVEAU
   });

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  String token = '';
  bool dejaVuPub = true;
  bool contact_whatsapp = false;
  bool contact_afrolook = false;
  double homeIconSize = 20;
  // late int app_version_code=0;

  GlobalKey btnKey = GlobalKey();
  GlobalKey btnKey2 = GlobalKey();
  GlobalKey btnKey3 = GlobalKey();
  GlobalKey btnKey4 = GlobalKey();
  final _formKey = GlobalKey<FormState>();
  GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late UserAuthProvider authProvider =
  Provider.of<UserAuthProvider>(context, listen: false);

  late UserShopAuthProvider authProviderShop =
  Provider.of<UserShopAuthProvider>(context, listen: false);
  late CategorieProduitProvider categorieProduitProvider =
  Provider.of<CategorieProduitProvider>(context, listen: false);
  late UserProvider userProvider =
  Provider.of<UserProvider>(context, listen: false);
  final List<String> noms = ['Alice', 'Bob', 'Charlie'];
  late PostProvider postProvider =
  Provider.of<PostProvider>(context, listen: false);
  TextEditingController commentController = TextEditingController();
  List<Post> listConstposts=[];
  List<ArticleData> articles=[];
  List<UserServiceData> userServices=[];
  List<Canal> canaux=[];
  Color _color =Colors.blue;
  TabController? _tabController;
  StreamSubscription<void>? _newContentSub;
  int _unreadNotificationsCount = 0;
  int _unreadDatingCount = 0;
  bool _startupModalsDone = false;
  DateTime? _lastToastTime;
  List<NotificationData> _latestUnreadNotifs = [];
  String _appVersion = '';
  int? _shorebirdPatch;
  Widget? _desktopSection;
  String? _desktopSectionTitle;
  StreamSubscription<Map<String, dynamic>>? _liveNavSub;

  // Liste des onglets avec texte et icônes
  bool isLoading = false;
  void _changeColor() {
    final List<Color> colors = [
      Colors.blue,
      Colors.green,
      Colors.brown,
      Colors.blueAccent,
      Colors.red,
      Colors.yellow,
    ];
    final random = Random();
    _color = colors[random.nextInt(colors.length)];
  }
  void _setDesktopSection(Widget widget, String title) {
    setState(() {
      _desktopSection = widget;
      _desktopSectionTitle = title;
    });
  }

  void _clearDesktopSection() {
    setState(() {
      _desktopSection = null;
      _desktopSectionTitle = null;
    });
  }

  void _onScroll() => _showNotificationToastIfNeeded();

  Future<void> _launchUrl(Uri url) async {
    if (!await launchUrl(url)) {
      throw Exception('Could not launch $url');
    }
  }





  late MixedFeedService _mixedFeedService;
  bool _isGlobalContentLoading = false;
  late AnimationController _headerCtrl;
  double _scrollAccum = 0;

  Timer? _notifTimer;
  bool _buttonEnabled = true;
  RandomColor _randomColor = RandomColor();

  final ScrollController _scrollController = ScrollController();

  int postLenght = 8;
  int limitePosts = 100;
  int limiteUsers = 200;
  bool is_actualised = false;
  late AnimationController _starController;
  late AnimationController _unlikeController;
  String formatNumber(int number) {
    if (number >= 1000) {
      double nombre = number / 1000;
      return nombre.toStringAsFixed(1) + 'k';
    } else {
      return number.toString();
    }
  }

  void _initializeFeedService() {
    // Utiliser le service préchargé ou en créer un nouveau
    if (widget.preloadedFeedService != null) {
      _mixedFeedService = widget.preloadedFeedService!;
      printVm('🎯 Service de feed préchargé utilisé: ${_mixedFeedService!.preparedPostsCount} posts prêts');

      // 🔥 CHARGER LE CONTENU GLOBAL — décalé pour laisser les posts charger
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(seconds: 4), () async {
          if (mounted) {
            await _mixedFeedService!.loadGlobalContentFromPage();
            printVm('🌍 Contenu global chargé depuis MyHomePage');
          }
        });
      });
    } else {
      // Créer un nouveau service si pas de service préchargé
      _mixedFeedService = MixedFeedService(
        authProvider: authProvider,
        categorieProvider: categorieProduitProvider,
        postProvider: postProvider,
        chroniqueProvider: Provider.of<ChroniqueProvider>(context, listen: false),
        contentProvider: Provider.of<ContentProvider>(context, listen: false),
      );

      // Préparer les posts et charger le contenu global — décalé pour laisser les posts charger
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(const Duration(seconds: 4), () async {
          final currentUserId = authProvider.loginUserData.id;
          if (mounted && currentUserId != null) {
            await _mixedFeedService!.loadGlobalContentFromPage();
            printVm('🔄 Nouveau service créé: ${_mixedFeedService!.preparedPostsCount} posts prêts');
          }
        });
      });
    }
  }

  String formaterDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays < 1) {
      // Si c'est le même jour
      if (difference.inHours < 1) {
        // Si moins d'une heure
        if (difference.inMinutes < 1) {
          return "publié il y a quelques secondes";
        } else {
          return "publié il y a ${difference.inMinutes} minutes";
        }
      } else {
        return "publié il y a ${difference.inHours} heures";
      }
    } else if (difference.inDays < 7) {
      // Si la semaine n'est pas passée
      return "publié ${difference.inDays} jours plus tôt";
    } else {
      // Si le jour est passé
      return "publié depuis ${DateFormat('dd MMMM yyyy').format(dateTime)}";
    }
  }
  List<UserData> userList=[];
  PopupMenu? postmenu;

  String formatAbonnes(int nbAbonnes) {
    if (nbAbonnes >= 1000) {
      double nombre = nbAbonnes / 1000;
      return nombre.toStringAsFixed(1) + 'k';
    } else {
      return nbAbonnes.toString();
    }
  }

  bool isUserAbonne(List<String> userAbonnesList, String userIdToCheck) {
    return userAbonnesList.any((userAbonneId) => userAbonneId == userIdToCheck);
  }

  bool isIn(List<String> users_id, String userIdToCheck) {
    return users_id.any((item) => item == userIdToCheck);
  }

  bool isMyFriend(List<String> userfriendList, String userIdToCheck) {
    return userfriendList.any((userfriendId) => userfriendId == userIdToCheck);
  }

  void _listenUnreadNotifications() {
    final currentUserId = authProvider.loginUserData?.id;
    if (currentUserId == null) return;

    // Réinitialiser l'état statique du toast (important après hot-reload)
    NotificationToast.reset();

    bool _firstEvent = true;

    Future<void> refresh() async {
      try {
        // Pastille : non lues par type, comptées par le serveur (exactes, au-delà de 99 aussi) ; les 2 dernières ne sont relues que s'il y en a de nouvelles
        const datingTypes = {'DATING_LIKE', 'DATING_MATCH', 'DATING_SUPER_LIKE', 'DATING_MESSAGE'};
        final byType = await ChatApi.unreadCountsByType();
        if (!mounted) return;
        final dating = byType.entries.where((e) => datingTypes.contains(e.key)).fold<int>(0, (a, e) => a + e.value);
        final nonDating = byType.entries.where((e) => !datingTypes.contains(e.key)).fold<int>(0, (a, e) => a + e.value);
        var latest = _latestUnreadNotifs;
        if (nonDating == 0) {
          latest = const [];
        } else if (nonDating != _unreadNotificationsCount || latest.isEmpty) {
          final page = await ChatApi.notifications(unreadOnly: true, limit: 6);
          latest = page.items.map(notificationFromApi).where((n) => !datingTypes.contains(n.type)).take(2).toList();
        }
        if (!mounted) return;
        setState(() {
          _unreadNotificationsCount = nonDating;
          _unreadDatingCount = dating;
          _latestUnreadNotifs = latest;
        });

        if (_unreadNotificationsCount > 0) {
          if (_firstEvent) {
            // Premier événement au démarrage : délai 2s pour que l'Overlay soit prêt
            _firstEvent = false;
            Future.delayed(const Duration(seconds: 2), () {
              if (mounted) _showNotificationToastIfNeeded();
            });
          } else if (_lastToastTime == null) {
            // Nouvelle notif arrivée pendant la session
            _showNotificationToastIfNeeded();
          }
        } else {
          _firstEvent = false;
        }
      } catch (e) {
        printVm('❌ Erreur de lecture des notifications (API) : $e');
      }
    }

    _notifTimer?.cancel();
    refresh();
    _notifTimer = Timer.periodic(const Duration(seconds: 60), (_) => refresh());
  }

  void _showNotificationToastIfNeeded() {
    // Pas de bannière tant que les fenêtres de démarrage ne sont pas fermées
    if (!_startupModalsDone) return;
    final now = DateTime.now();
    if (_lastToastTime != null &&
        now.difference(_lastToastTime!) < const Duration(minutes: 5)) return;
    if (_unreadNotificationsCount <= 0) return;
    _lastToastTime = now;
    NotificationToast.show(
      context: context,
      count: _unreadNotificationsCount,
      latestNotifs: _latestUnreadNotifs,
      onTap: () => Navigator.pushNamed(context, '/mes_notifications'),
    );
  }


  void onClickMenu(PopUpMenuItemProvider item) {
    printVm('Click menu -> ${item.menuTitle}');
  }

  void onDismiss() {
    printVm('Menu is dismiss');
  }

  void onShow() {
    printVm('Menu is show');
  }









  Widget menu(BuildContext context, double w, h) {
    bool onTap = false;
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);

    return RefreshIndicator(
      onRefresh: () async {
        await authProvider.getCurrentUser(authProvider.loginUserData!.id!);
      },
      child: Drawer(
        // 90 % sur téléphone, 380 px au plus sur iPad et ordinateur
        width: (MediaQuery.of(context).size.width * 0.9).clamp(0.0, 380.0),
        backgroundColor: colors.background,
        child: Column(
          children: <Widget>[
            DrawerHeader(
              decoration: BoxDecoration(
                color: colors.background,
              ),
              child: ListView(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      child: Logo(),
                      height: 50,
                      width: 150,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      showUserDetailsModalDialog(authProvider.loginUserData, w, h, context);
                    },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8.0),
                              child: CircleAvatar(
                                backgroundImage: NetworkImage(
                                    '${authProvider.loginUserData.imageUrl!}'),
                                onBackgroundImageError: (_, __) {},
                              ),
                            ),
                            SizedBox(height: 2),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          child: TextCustomerUserTitle(
                                            titre: "@${authProvider.loginUserData.pseudo}",
                                            fontSize: SizeText.homeProfileTextSize,
                                            couleur: colors.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),],
                                    ),
                                    SizedBox(width: 5),
                                    UserBadgeWidget(user: authProvider.loginUserData, size: 15),
                                  ],
                                ),

                                /// ✅ Bouton à droite
                                TextButton(
                                  onPressed: () {
                                    Navigator.pop(context);

                                    Navigator.pushNamed(context, '/home_profile_user');
                                  },
                                  child: Text(
                                    l10n.btnViewProfile,
                                    style: TextStyle(
                                      color: colors.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            )                          ],
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            children: [
                              TextCustomerUserTitle(
                                titre: "".toUpperCase(),
                                fontSize: SizeText.homeProfileTextSize,
                                couleur: colors.textPrimary,
                                fontWeight: FontWeight.w400,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                children: [
                  // ── Raccourcis : portefeuille, recharge, retrait ──────────
                  _drawerShortcuts(context, colors),

                  // ── Épinglés ───────────────────────────────────────────────
                  _dItem(context, colors,
                      icon: Icons.account_circle_rounded,
                      label: l10n.menuProfile,
                      onTap: () => Navigator.pushNamed(context, '/home_profile_user')),
                  _dItem(context, colors,
                      icon: Icons.account_balance_wallet_rounded,
                      label: context.tr('Mon portefeuille'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MonetisationPage()))),
                  // Récompenses (en haut du menu) : Premium temporaire, journée sans pub… en regardant des pubs (si les pubs sont actives)
                  if (RewardsService.available(authProvider.loginUserData))
                    _dItem(context, colors,
                        icon: Icons.card_giftcard_rounded,
                        iconColor: const Color(0xFFFFD700),
                        label: context.tr('Récompenses'),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RewardsPage()))),
                  // Top stars : le classement des comptes par points
                  _dItem(context, colors,
                      icon: Icons.emoji_events_rounded,
                      iconColor: const Color(0xFFFFD700),
                      label: l10n.menuTopStars,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserClassement()))),
                  _dItem(context, colors,
                      icon: Icons.school_rounded,
                      label: context.tr('Tous les tutoriels'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TutoListPage()))),

                  // ── Applications ───────────────────────────────────────────
                  _dSection(colors, 'Applications'),
                  // Quiz & Étude : un seul module (jeu de culture, parcours scolaires et diplômes), à la place d'Afro Love qui passe en bas du menu
                  _dItem(context, colors,
                      icon: Icons.school_rounded,
                      iconColor: const Color(0xFF2ECC71),
                      label: context.tr('Quiz & Étude'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizEtudeHubPage()))),
                  // Boutique (AfroShop) et commandes (achats, ventes, négociations de la vente en direct)
                  if (!kIsAppleStore)
                    _dItem(context, colors,
                        icon: Icons.store_mall_directory,
                        iconColor: const Color(0xFFF9A825),
                        label: l10n.menuAfroshopMarket,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeAfroshopPage(title: '')))),
                  _dItem(context, colors,
                      icon: Icons.shopping_bag_outlined,
                      iconColor: const Color(0xFFF9A825),
                      label: context.tr('Mes commandes'),
                      trailing: const OrdersTodoPill(),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveShopOrdersPage())).then((_) => OrdersTodo.refresh(force: true))),
                  // Vente en direct : choisir ses articles puis passer en live (l'administration de la vente en direct est dans le hub d'administration)
                  _dItem(context, colors,
                      icon: Icons.live_tv_rounded,
                      iconColor: const Color(0xFFE53935),
                      label: context.tr('Vente en direct'),
                      onTap: () => startMyShoppingLive(context)),
                  // Musique : titres gratuits et d'artistes, bibliothèque, favoris, titres téléchargés
                  _dItem(context, colors,
                      icon: Icons.library_music_rounded,
                      iconColor: const Color(0xFFE91E63),
                      label: context.tr('Musique'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MusicPage()))),

                  // ── Mes contenus ───────────────────────────────────────────
                  _dSection(colors, 'Mes contenus'),
                  _dItem(context, colors,
                      icon: FontAwesome.tv,
                      label: l10n.menuMyLives,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserLivesPage()))),
                  _dItem(context, colors,
                      icon: Icons.history_toggle_off_sharp,
                      label: l10n.menuMyChroniques,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyChroniquesPage()))),
                  _dItem(context, colors,
                      icon: Icons.bookmark_rounded,
                      label: l10n.menuFavorites,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FavoritePostsPage()))),

                  // ── Cartoon Cinéma (21/11/2026) ─────────
                  _dItem(context, colors,
                      icon: Icons.movie_filter_rounded,
                      iconColor: colors.navInactive,
                      label: context.tr('Cartoon Cinéma'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaHomePage(source: 'menu')))),

                  // ── Business (contenus payants masqués sur iPhone) ─────────
                  if (!kIsAppleStore) ...[
                    _dSection(colors, 'Business'),
                    _dItem(context, colors,
                        icon: Icons.play_lesson_outlined,
                        iconColor: colors.navInactive,
                        label: context.tr('Contenu Business'),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DashboardContentScreen()))),
                  ],

                  // ── Paramètres ─────────────────────────────────────────────
                  _dSection(colors, 'Paramètres'),
                  Consumer<ThemeProvider>(
                    builder: (context, themeProvider, _) => _dItem(context, colors,
                        icon: colors.isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                        iconColor: colors.supportAccent,
                        label: colors.isDark ? l10n.menuDarkMode : l10n.menuLightMode,
                        closeDrawer: false,
                        trailing: Switch(
                          value: themeProvider.themeMode == ThemeMode.dark,
                          activeColor: colors.primary,
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          onChanged: (value) => themeProvider.setThemeMode(value ? ThemeMode.dark : ThemeMode.light),
                        ),
                        onTap: () => themeProvider.toggleTheme()),
                  ),
                  Consumer<LocaleProvider>(
                    builder: (context, localeProvider, _) => _dItem(context, colors,
                        icon: Icons.language_rounded,
                        label: l10n.menuLanguage,
                        closeDrawer: false,
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.surfaceVariant,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: colors.primary, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                kSupportedLocales[localeProvider.locale.languageCode] ?? '🇫🇷 Français',
                                style: TextStyle(color: colors.primary, fontWeight: FontWeight.bold, fontSize: 13),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.expand_more, color: colors.primary, size: 16),
                            ],
                          ),
                        ),
                        onTap: () => _showLanguagePicker(context, localeProvider)),
                  ),
                  _dItem(context, colors,
                      icon: Icons.info_rounded,
                      label: l10n.menuNewsInfo,
                      onTap: () => Navigator.pushNamed(context, '/app_info')),
                  _dItem(context, colors,
                      icon: Icons.gavel_rounded,
                      label: context.tr('Règles & Confidentialité'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReglesConfidentialitePage()))),
                  _dItem(context, colors,
                      icon: Icons.cleaning_services_outlined,
                      label: context.tr('Vider le cache des posts'),
                      closeDrawer: false,
                      onTap: () => _clearCacheAndRefresh(context)),
                  _dItem(context, colors,
                      icon: Icons.contact_mail_rounded,
                      label: l10n.menuContacts,
                      onTap: () => Navigator.pushNamed(context, '/contact')),
                  _dItem(context, colors,
                      icon: Icons.ios_share_rounded,
                      label: l10n.menuShareApp,
                      closeDrawer: false,
                      onTap: () => showShareAppSheet(context)),
                  const SizedBox(height: 8),
                ],
              ),
            ),

            SizedBox(height: 5),
            Text(
              _appVersion.isEmpty
                  ? 'Version: ...'
                  : _shorebirdPatch != null
                      ? 'Version: $_appVersion (patch $_shorebirdPatch)'
                      : 'Version: $_appVersion',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: colors.textSecondary,
              ),
            ),

            Container(
              child: Align(
                alignment: FractionalOffset.bottomCenter,
                child: Column(
                  children: <Widget>[
                    Divider(color: colors.primary), // Séparateur vert
                    ListTile(
                      leading: Icon(
                        Icons.exit_to_app,
                        color: colors.primary,
                      ),
                      title: TextCustomerMenu(
                        titre: l10n.menuLogout,
                        fontSize: 15,
                        couleur: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onTap: () async {
                        await authProvider.logout(context);

                      },
                    ),
                    ListTile(
                      leading: Icon(Icons.delete_forever_rounded, color: colors.danger),
                      title: TextCustomerMenu(
                        titre: context.tr('Supprimer mon compte'),
                        fontSize: 14,
                        couleur: colors.danger,
                        fontWeight: FontWeight.w600,
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountDeletionPage()));
                      },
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



  /// Lecture répétée d'un compteur de l'API (pas de flux temps réel côté serveur) : une valeur tout de suite, puis toutes les [every].
  Stream<int> _pollCount(Future<int> Function() read, {Duration every = const Duration(seconds: 45)}) async* {
    while (mounted) {
      try {
        yield await read();
      } catch (e) {
        printVm('❌ Compteur (API) en échec : $e');
      }
      await Future.delayed(every);
    }
  }

  Stream<int> getNbrInvitation() => _pollCount(() async {
        // Pastille : 100 invitations en attente au plus
        final page = await UsersApi.invitations(direction: 'received', status: 'pending', limit: 100);
        final n = page.items.length;
        userProvider.countInvitations = n;
        return n;
      });

  // Un seul abonnement pour tout l'écran d'accueil. Avant, chaque reconstruction de la barre de navigation créait de nouveaux
  // abonnements (messages non lus + tous les groupes de la personne) : autant de lectures Firestore facturées en plus.
  Stream<int>? _invitationsShared;
  StreamSubscription<int>? _invitationsKeepAlive;
  int _lastInvitations = 0;
  Stream<int> sharedInvitationsStream() {
    return _invitationsShared ??= () {
      final s = getNbrInvitation().asBroadcastStream();
      _invitationsKeepAlive = s.listen((v) => _lastInvitations = v);
      return s;
    }();
  }

  Stream<int>? _messagesShared;
  StreamSubscription<int>? _messagesKeepAlive;
  int _lastMessages = 0;
  Stream<int> sharedMessagesStream() {
    return _messagesShared ??= () {
      final s = getNbrMessageNonLu().asBroadcastStream();
      _messagesKeepAlive = s.listen((v) => _lastMessages = v);
      return s;
    }();
  }

  /// Messages non lus : conversations 1 à 1 (compteur de l'API) + groupes (`GET /groups/unread-count`, calculé par le serveur).
  Stream<int> getNbrMessageNonLu() => _pollCount(() async {
        final direct = await ChatApi.unreadConversations();
        var groups = 0;
        try {
          groups = await ChatApi.unreadGroups();
        } catch (_) {}
        printVm('messages non lus : directs $direct, groupes $groups');
        return direct + groups;
      });

  Future<bool> hasShownDialogToday() async {
    printVm("====hasShownDialogToday====");
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    final String lastShownDateKey = 'lastShownDialogDate2';
    DateTime now = DateTime.now();
    String nowDate = DateFormat('dd, MMMM, yyyy').format(now);
    if (prefs.getString(lastShownDateKey) == null &&
        prefs.getString(lastShownDateKey) != "${nowDate}") {
      prefs.setString(lastShownDateKey, nowDate);
      return true;
    } else {
      return false;
    }
  }

  Future<void> _checkAndShowDialog() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String lastShownDate = prefs.getString('lastShownDate') ?? '';

    String todayDate = DateTime.now().toIso8601String().split('T')[0];
    // _showChatXiloDialog();

    if (lastShownDate != todayDate) {

      // _showChatXiloDialog();
      // Show the dialog
      // Timer(Duration(seconds: 20), () {
      //   _showServiceDialog();
      // });
      // showDialog(
      //   context: context,
      //   builder: (context) => Dialog(
      //     child: ArticleBottomSheet(),
      //   ),
      // );
      // Update the last shown date
      await prefs.setString('lastShownDate', todayDate);
    }
  }

  List<Post> listVideos=[];
  late final AppLifecycleListener _lifecycleListener;
  final PresenceService _presenceService = PresenceService();

  Future<void> _loadVersionInfo() async {
    final info = await PackageInfo.fromPlatform();
    final patchInfo = await ShorebirdUpdater().readCurrentPatch();
    if (mounted) {
      setState(() {
        _appVersion = info.version;
        _shorebirdPatch = patchInfo?.number;
      });
    }
  }

  /// Met à jour silencieusement le pays de l'utilisateur via GPS, une fois par mois.
  Future<void> _checkAndUpdateCountryMonthly() async {
    if (kIsWeb) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastUpdateMs = prefs.getInt('countryLastUpdatedMs');
      final now = DateTime.now().millisecondsSinceEpoch;
      const thirtyDaysMs = 30 * 24 * 60 * 60 * 1000;

      if (lastUpdateMs != null && (now - lastUpdateMs) < thirtyDaysMs) return;

      // Ne pas demander la permission ici — seulement si déjà accordée
      final status = await Permission.location.status;
      if (!status.isGranted) return;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.low,
        timeLimit: const Duration(seconds: 8),
      );

      final placemarks =
          await placemarkFromCoordinates(position.latitude, position.longitude);
      if (placemarks.isEmpty) return;

      final pm = placemarks.first;
      final newCode = pm.isoCountryCode ?? '';
      if (newCode.isEmpty) return;

      final existing =
          Map<String, String>.from(authProvider.loginUserData.countryData ?? {});
      authProvider.loginUserData.countryData = {
        ...existing,
        'countryCode': newCode,
        'country': pm.country ?? existing['country'] ?? '',
        'state': pm.administrativeArea ?? existing['state'] ?? '',
        'city': pm.locality ?? existing['city'] ?? '',
      };

      await authProvider.updateUserCountryCode(authProvider.loginUserData);
      await prefs.setInt('countryLastUpdatedMs', now);
      printVm('🌍 Pays mis à jour automatiquement: $newCode');
    } catch (e) {
      printVm('⚠️ Mise à jour pays mensuelle échouée: $e');
    }
  }

  @override
  void initState() {
    // _changeColor();
    super.initState();
    CinemaHomePage.refreshUnseen();   // pastille du bouton Cinéma (21/11/2026)
    // Achats App Store interrompus (iOS) : Apple les redonne à l'écoute, ils sont vérifiés puis crédités.
    AppleIapService.instance.start();
    // Achats Google Play (Android) interrompus : Google les redonne à l'écoute, ils sont vérifiés puis crédités.
    GooglePlayIapService.instance.start();
    // Devise d'affichage : pays du profil (sinon celui du téléphone)
    CurrencyService.instance.setCountry(authProvider.loginUserData.countryData?['countryCode']);
    // Devise choisie par la personne (compte, sinon ce téléphone)
    CurrencyService.instance.loadOverride(serverValue: authProvider.loginUserData.displayCurrency);
    // Mesure des lectures Firestore par écran (diagnostic temporaire) : envoi groupé toutes les 10 minutes.
    ReadMeter.instance.start();
    // Utilisateurs bloqués : leurs contenus sont masqués immédiatement dans le fil.
    BlockService.instance.start();
    _headerCtrl = AnimationController(
      vsync: this,
      value: 1.0,
      duration: const Duration(milliseconds: 300),
      reverseDuration: const Duration(milliseconds: 200),
    );
    // Attendre que le widget soit construit

    // Future.microtask(() {
    //   InactiveUserReminderService.checkAndNotifyInactiveUsers();
    // });

    // 🔥 Lancer la présence automatique dès l'accès à la Home
    _loadVersionInfo();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Pubs AdMob du fil chargées d'avance : prêtes avant qu'on arrive à leur emplacement
      AdmobNativePool.warmUpWhenReady(context, authProvider.loginUserData);
      ViralService.start();   // « +N » de l'onglet 🔥 Viral, relu toutes les 3 minutes
      _handleInitialDestination();
      // Gestion des notifications à chaud (app déjà ouverte)
      // Décalé de 3s pour laisser les posts charger sans concurrence Firestore
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted) authProvider.loadAdvertisements();
      });

      _listenUnreadNotifications();
      final String? uid = authProvider.loginUserData?.id;
      if (uid != null) {
        _presenceService.startHeartbeat(uid);
      }

      // Mise à jour silencieuse du pays en arrière-plan (max 1x/mois)
      _checkAndUpdateCountryMonthly();

      // Fête nationale, fête de l'Afrique, Noël, Nouvel An… : invitation à créer une carte (une fois par fête)
      // Vœux du jour (Noël, 31 décembre, 1er janvier) : fenêtre obligatoire de 5 secondes, une seule fois par compte
      Future.delayed(const Duration(seconds: 3), () async {
        if (!mounted) return;
        final u = authProvider.loginUserData;
        await GreetingService.showIfDue(context, userId: u?.id, firstName: (u?.prenom?.isNotEmpty ?? false) ? u!.prenom : u?.pseudo);
      });
      Future.delayed(const Duration(seconds: 9), () async {
        // on laisse la fenêtre de vœux finir avant d'inviter à créer une carte
        while (mounted && GreetingService.isShowing) {
          await Future.delayed(const Duration(seconds: 1));
        }
        if (mounted) await CardEvents.maybeShow(context);
        // campagnes récentes à partager pour gagner (de temps en temps, après les autres fenêtres)
        if (mounted) await SharePromo.maybeShow(context);
      });
      // Web : retour de la page de paiement par carte → annonce du résultat (pièces créditées ou paiement échoué)
      if (kIsWeb) {
        Future.delayed(const Duration(seconds: 3), () {
          if (mounted) CardCoinPage.resume(context);
        });
      }
      // Préchargement des groupes Gold/officiels pour la liste des groupes
      context.read<GoldGroupsProvider>().load();
    });
    _initializeFeedService();
    _scrollController.addListener(_onScroll);

    // Écouter les navigations en direct (app déjà ouverte, tap notif WorkManager)
    _liveNavSub = NavigationCacheService().liveNavigationStream.listen(_handleLiveNavigation);

    // Mise à jour popularité différée — appDefaultData.appTotalPoints peut être 0 au démarrage
    Future.delayed(const Duration(seconds: 6), () {
      if (mounted && authProvider.appDefaultData.appTotalPoints > 0) {
        userProvider.updateTopUsersPopularity(authProvider.appDefaultData);
      }
    });
    // userProvider.getTopAfrolookeur().then((value) {
    //   // TopFiveModal.showTopFiveModal(context, value.take(5).toList());
    // },);
    //
    // _setUserOnline();
    // _initializeLifecycleListener();
    if(!widget.isOpenLink){
      // TopLiveGridModal.showTopLiveGridModal(context);
      // TopProductsGridModal.showTopProductsGridModal(context);

      // Remplacer l'appel direct par le gestionnaire de modals
      //
      //   WidgetsBinding.instance.addPostFrameCallback((_) {
      //     // Utiliser la version avancée pour plus de contrôle
      //     AdvancedModalManager.showModalsWithSmartDelay(context);
      //   });
      //   ChallengeIntegration.initialize();
      // AdvancedModalManager.showModalsWithSmartDelay(context);

        WidgetsBinding.instance.addPostFrameCallback((_) async {
          // Fenêtres de démarrage affichées une par une (avant : jusqu'à 6 en même temps).
          // Si une mise à jour est obligatoire, seule la fenêtre de mise à jour s'affiche.
          await authProvider.checkAppVersionAndProceed(context, () {
            _runStartupModals();
          });

        });


    }
    // userProvider.getAllUsers().then((value) {
    //   // TopFiveModal.showTopFiveModal(context, value.take(5).toList());
    // });


    // _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController = TabController(length: 7, vsync: this);
    // Écouter le changement d'onglet
    _tabController!.addListener(() {
      if (_tabController!.indexIsChanging) return;

      // index 1 → 🕒 Récents : un VRAI onglet de cet écran (RecentPostsView), il ne s'ouvre pas dans une autre page
      // index 2 → 🔥 Viral (push + retour à 0 ; le « +N » est relu au retour)
      if (_tabController!.index == 2) {
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ViralPage())).then((_) {
          ViralService.refresh(force: true);
          _tabController!.animateTo(0);
        });
      }
      // index 3 → Sport (push + retour à 0)
      if (_tabController!.index == 3) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                HomeSportPostPage(type: TabBarType.SPORT.name),
          ),
        ).then((_) {
          _tabController!.animateTo(0);
        });
      }
      // index 5 → Actualités (push + retour à 0) ; le fil Découverte reste dans le menu
      if (_tabController!.index == 5) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                const NewsJournalPage(),
          ),
        ).then((_) {
          _tabController!.animateTo(0);
        });
      }
      // index 6 → Défis (push + retour à 0)
      if (_tabController!.index == 6) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const DefiDiscoverPage()),
        ).then((_) {
          _tabController!.animateTo(0);
        });
      }
    });


    WidgetsBinding.instance.addObserver(this);

    // Publication terminée : on revient sur le premier onglet (le fil montre le nouveau contenu en tête)
    _newContentSub = NewContentBus.instance.homeRequests.listen((_) {
      if (mounted && _tabController != null && _tabController!.index != 0) _tabController!.animateTo(0);
    });
  }



  // Réagit aux navigations émises en direct par WorkManager (app déjà ouverte)
  void _handleLiveNavigation(Map<String, dynamic> data) {
    if (!mounted) return;
    final type = data['type'] as String?;
    switch (type) {
      case 'screen':
        _openScreen(data['screen'] as String?);
        break;
      case 'live':
        _navigateToLive(data['liveId'] as String?);
        break;
      case 'creator':
        final userId = data['userId'] as String?;
        if (userId != null && userId.isNotEmpty) {
          UsersApi.publicProfile(userId).then((json) {
            if (!mounted) return;
            Navigator.push(context, MaterialPageRoute(builder: (_) => OtherUserPage(otherUser: userFromApi(json))));
          }).catchError((_) {});
        }
        break;
      case 'canal':
        final canalId = data['canalId'] as String?;
        if (canalId != null && canalId.isNotEmpty) {
          CanauxApi.get(canalId, myId: authProvider.loginUserData.id).then((canal) {
            if (!mounted) return;
            Navigator.push(context, MaterialPageRoute(builder: (_) => CanalDetails(canal: canal)));
          }).catchError((_) {});
        }
        break;
    }
  }

  void _handleInitialDestination() {
    final dest = widget.initialDestination;
    if (dest == null) return;

    switch (dest.type) {
      case 'post':
        if (dest.post != null) {
          // Stack : home → notifications → post (retour = liste des notifs) ; mention, réponse… : les commentaires, ouverts sur le commentaire concerné
          final cid = dest.commentId;
          _navigateViaNotifications(() => cid != null && cid.isNotEmpty ? openCommentThread(context, dest.post!, cid) : _navigateToPostWidget(dest.post!));
        }
        break;
      case 'chat':
        if (dest.chat != null) {
          _navigateToChatWidget(dest.chat!);
        }
        break;
      case 'chronique':
        if (dest.chroniqueId != null) {
          _navigateViaNotifications(() => _navigateToChroniqueDetail(dest.chroniqueId!));
        }
        break;
      case 'chronique_home':
        _navigateToChroniqueHome();
        break;
      case 'invitation':
        _navigateToInvitations();
        break;
      case 'acceptInvitation':
        _navigateToFriends();
        break;
      case 'parrainage':
        _navigateToParrainage();
        break;
      case 'article':
        _navigateToNotifications();
        break;
      case 'group':
        if (dest.joinCode != null) {
          AppLinkService().navigateToGroup(context, dest.joinCode!);
        }
        break;
      case 'contenu':
        // Contenus payants masqués sur iPhone pour le moment
        if (dest.content != null && !kIsAppleStore) {
          _navigateViaNotifications(() => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ContentDetailPage(content: dest.content!)),
          ));
        }
        break;
      case 'creator':
        if (dest.creatorId != null) {
          _navigateViaNotifications(() {
            UsersApi.publicProfile(dest.creatorId!).then((json) {
              if (!mounted) return;
              Navigator.push(context, MaterialPageRoute(builder: (_) => OtherUserPage(otherUser: userFromApi(json))));
            }).catchError((_) {});
          });
        }
        break;
      case 'canal':
        if (dest.canal != null) {
          _navigateViaNotifications(() => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => CanalDetails(canal: dest.canal!)),
          ));
        }
        break;
      case 'live':
        _navigateToLive(dest.liveId);
        break;
      case 'screen':
        _openScreen(dest.screen);
        break;
    // 'home' : ne rien faire
    }
  }

  /// Écran demandé par une notification (rappels programmés, gains, classement, création…). Inconnu ou « home » : on reste sur l'accueil.
  void _openScreen(String? screen) {
    Widget? page;
    // « consultation:<identifiant>:<rôle> » : file d'attente, appel ou rendez-vous (notification) ; l'expert va à son espace, le patient à sa file ou à l'appel
    if (screen != null && screen.startsWith('consultation:')) {
      final parts = screen.split(':');
      final id = parts.length > 1 ? parts[1] : '';
      final role = parts.length > 2 ? parts[2] : '';
      if (role == 'expert') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ExpertSpacePage()));
      } else {
        Navigator.push(context, MaterialPageRoute(builder: (_) => ConsultationQueuePage(consultationId: id, media: 'audio')));
      }
      return;
    }
    if (screen == 'consultation_home') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ConsultationExpertsPage()));
      return;
    }
    // « cinema:<épisode>[:<commentaire>] », « cinema_serie:<titre> », « cinema_creator » (19/12/2026)
    if (screen != null && screen.startsWith('cinema')) {
      final parts = screen.split(':');
      final Widget page = parts.first == 'cinema_creator'
          ? const CinemaCreatorPage()
          : parts.first == 'cinema_serie' && parts.length > 1
              ? CinemaTitlePage(titleId: parts[1])
              : parts.length > 1
                  ? CinemaPlayerPage(episodeId: parts[1], replyTo: parts.length > 2 ? parts[2] : null)
                  : const CinemaHomePage();
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));
      return;
    }
    // « news:<identifiant> » : un article d'actualité (notification)
    if (screen != null && screen.startsWith('news:')) {
      page = NewsDetailPage(postId: screen.substring(5));
      Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
      return;
    }
    switch (screen) {
      case 'news_journal':
        page = const NewsJournalPage();
        break;
      case 'quiz':
        page = const QuizHomePage();
        break;
      case 'etude':
        page = const EtudeHomePage();
        break;
      case 'contes':
        page = const ContesHomePage();
        break;
      case 'monetisation':
        page = MonetisationPage();
        break;
      case 'share_earn':
        page = const ShareEarnPage();
        break;
      case 'offerwall_tasks':
        page = const OfferwallTasksPage();
        break;
      case 'live_create':
        page = CreateLivePage();
        break;
      case 'canal_create':
        page = NewCanal();
        break;
      case 'group_create':
        page = const CreateGroupPage();
        break;
      case 'weekly_commentators':
        page = const WeeklyTopCommentatorsPage();
        break;
      case 'music':
        page = const MusicPage();
        break;
      case 'artist_space':
        page = const MyArtistSoundsPage();
        break;
      case 'notifications':
        page = MesNotification();
        break;
      case 'admin_moderation':   // publication retenue par le contrôle IA (équipe)
        page = const ModerationReportsPage();
        break;
      case 'live_list':
        Navigator.pushNamed(context, '/list_live');
        return;
      case 'whatsapp':
      case 'facebook':
      case 'tiktok':
        openSocial(screen!); // WhatsApp : la CHAÎNE d'Afrolook
        return;
      case 'defi':
        page = const DefiDiscoverPage();
        break;
    }
    if (page != null) Navigator.push(context, MaterialPageRoute(builder: (_) => page!));
  }

// Implémentations des méthodes de navigation (vous les avez probablement déjà)
  void _navigateToPostWidget(Post post) {
    // notification d'un partage du Cinéma : la vidéo elle-même
    final cinema = cinemaPageForNotification(post.urlLink);
    if (cinema != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => cinema));
      return;
    }
    if (AppLayout.isDesktop(context)) {
      if (post.dataType == PostDataType.VIDEO.name) {
        _setDesktopSection(
          Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => PostDetailsVideoFormatTel(initialPost: post, isIn: false),
            ),
          ),
          context.tr('Vidéo'),
        );
      } else {
        _setDesktopSection(
          Navigator(
            onGenerateRoute: (_) => MaterialPageRoute(
              builder: (_) => DetailsPost(post: post),
            ),
          ),
          post.description ?? 'Post',
        );
      }
      return;
    }
    if (post.dataType == PostDataType.VIDEO.name) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PostDetailsVideoFormatTel(initialPost: post, isIn: false)),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => DetailsPost(post: post)),
      );
    }
  }

  void _navigateToChatWidget(Chat chat) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MyChat(title: 'mon chat', chat: chat)),
    );
  }

  void _navigateToChroniqueDetail(String chroniqueId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => ChroniqueDetailPage(initialChroniqueId: chroniqueId)),
    );
  }

  void _navigateToChroniqueHome() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ChroniqueHomePage()),
    );
  }

  Future<void> _navigateToLive(String? liveId) async {
    if (liveId == null || liveId.isEmpty) {
      Navigator.pushNamed(context, '/list_live');
      return;
    }
    try {
      Map<String, dynamic> row;
      try {
        row = await LivesApi.get(liveId);
      } on ApiException catch (e) {
        if (!mounted) return;
        if (e.status == 404) {
          Navigator.pushNamed(context, '/list_live');
          return;
        }
        rethrow;
      }
      if (!mounted) return;
      final live = postLiveFromApi(row);
      if (live.isLive) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => LivePage(
              liveId: live.liveId!,
              isHost: false,
              hostName: live.hostName ?? '',
              hostImage: live.hostImage ?? '',
              isInvited: false,
              postLive: live,
            ),
          ),
        );
      } else {
        // Live terminé → liste des lives
        Navigator.pushNamed(context, '/list_live');
      }
    } catch (_) {
      if (mounted) Navigator.pushNamed(context, '/list_live');
    }
  }

  void _navigateToInvitations() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MesInvitationsPage(context: context)),
    );
  }

  void _navigateToFriends() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => Amis()),
    );
  }

  void _navigateToParrainage() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MonetisationPage()),
    );
  }

  /// Pousse la page notifications dans la stack, puis appelle [then] sur le
  /// prochain frame pour empiler la destination finale au-dessus.
  /// Stack résultante : home → notifications → destination.
  void _navigateViaNotifications(VoidCallback then) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => MesNotification()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) then();
    });
  }

  void _navigateToNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => MesNotification()),
    );
  }


  /// Enchaîne les fenêtres de démarrage : la suivante s'ouvre à la fermeture de la précédente.
  /// Ordre : installer l'app (web) → centres d'intérêt → catégorie créateur → fenêtre du jour,
  /// puis la bannière des notifications non lues.
  Future<void> _runStartupModals() async {
    if (kIsWeb && mounted) await showInstallModal(context);
    if (mounted) await showInterestsOnboardingModal(context);
    if (mounted) await showCreatorCategoryOnboardingModal(context);
    if (mounted) await _showDailyModal();
    _startupModalsDone = true;
    if (mounted) _showNotificationToastIfNeeded();
  }

  Future<void> _showDailyModal() async {
    // Premier lancement sur HomeScreen → on laisse l'utilisateur découvrir l'app
    // librement. Les modals rotatifs ne démarrent qu'à partir de la 2e visite.
    if (await DailyModalService.isFirstHomeVisit()) return;

    // Période de priorité : uniquement affiliation + invite_amis jusqu'au 17 juillet 2026
    final priorityEnd = DateTime(2026, 7, 17);
    final inPriorityPeriod = DateTime.now().isBefore(priorityEnd);
    final modalKeys = inPriorityPeriod
        ? ['affiliation_marketing', 'remuneration', 'invite_amis']
        : [
            'remuneration',
            'invite_amis',
            'affiliation_marketing',
          ];
    final modalToShow = await DailyModalService.getModalToShowToday(modalKeys);
    if (modalToShow == null) return;

    await DailyModalService.markModalShownToday(modalToShow);
    if (!mounted) return;
    if (modalToShow == 'invite_amis') {
      await showInviteFriendsModal(context, authProvider.loginUserData);
    } else if (modalToShow == 'remuneration') {
      await showRemunerationAnnounceModal(context, authProvider.loginUserData.id!);
    }
  }


  @override
  void dispose() {
    ViralService.stop();
    _newContentSub?.cancel();
    _liveNavSub?.cancel();
    _invitationsKeepAlive?.cancel();
    _messagesKeepAlive?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _notifTimer?.cancel();
    _headerCtrl.dispose();
    // 🔥 Très important : Arrêter le timer à la destruction de la page
    _presenceService.stopHeartbeat();
    commentController.dispose();
    _scrollController.removeListener(_onScroll);
    NotificationToast.dismiss();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    printVm('🔄 GESTION ÉTAT APPLICATION NATIVE: $state');

    final String? uid = authProvider.loginUserData?.id;
    if (uid == null) return;

    switch (state) {
      case AppLifecycleState.resumed:
        printVm('🟢 REPRISE APPLICATION : Relance du Heartbeat');
        _presenceService.startHeartbeat(uid);
        ViralService.refresh();   // « +N » de l'onglet Viral
        // Réinitialiser le cooldown pour que le toast de notification s'affiche à chaque reprise
        NotificationToast.dismiss();
        _lastToastTime = null;
        if (mounted) _showNotificationToastIfNeeded();
        // stock d'annonces d'Afrolook : redemandé seulement s'il a plus de 30 minutes (sinon sans effet)
        authProvider.loadAdvertisements();
        break;

      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        printVm('🔴 FIN DE SESSION OU ARRIÈRE-PLAN PROLONGÉ : Forcer Offline');
        _presenceService.setForceOffline();
        break;

      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      // Optionnel : On peut couper le timer sans forcer le offline Firestore immédiatement
        _presenceService.stopHeartbeat();
        break;
    }
    }


  int _currentIndex = 0;
  final PageController _pageController = PageController();
  // 🔥 Clé permettant d'appeler les actions (filtre, son, actualiser) de
  // l'onglet "Découvrir" depuis la barre supérieure combinée de homeScreen.
  final GlobalKey<State<HomeConstPostTypePage>> _discoverKey = GlobalKey();
  // 🔥 Clés pour les onglets "Looks" (récents/populaires) — même principe :
  // permettent de déclencher le filtre pays et le rafraîchissement de leur
  // AppBar "Découvrir" (supprimée) depuis la barre supérieure combinée.
  final GlobalKey<State<HomeConstPostPage>> _looksRecentKey = GlobalKey();
  final GlobalKey<State<HomeConstPostPage>> _recentFeedKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    double width = MediaQuery.of(context).size.width;
    double iconSize = width * 0.065;
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);

    // Icônes réduites et centrées
    const double navIconSize = 24;
    const double actionIconSize = 22;

    // ── Layout Wide (Tablette / Desktop ≥ 576 px) ────────────────────────
    // Interface « ordinateur » (barre latérale) uniquement sur le web en grand écran :
    // iPad et tablettes ont la même interface que le téléphone (en-tête, navigation, menu complet).
    if (AppLayout.useDesktopShell(context)) {
      return _buildWideScaffold(context, colors, l10n, width, navIconSize, actionIconSize);
    }
    // ── Layout Mobile (< 576 px) ─────────────────────────────────────────

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: colors.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(44),
        child: Container(
          color: colors.surface,
          child: SafeArea(
            bottom: false,
            child: SizedBox(
              height: 44,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Menu drawer
                  GestureDetector(
                    onTap: () => _scaffoldKey.currentState!.openDrawer(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.menu, color: colors.textPrimary, size: 22),
                    ),
                  ),
                  GestureDetector(
                    onTap: _onLogoTap,
                    child: Text(
                      'Afrolook',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                        letterSpacing: 1.0,
                      ),
                    ).animate().fadeIn(duration: 400.ms).slideX(begin: -0.1, end: 0, duration: 400.ms, curve: Curves.easeOut),
                  ),
                  const Spacer(),
                  // Notifications
                  GestureDetector(
                    onTap: () => Navigator.pushNamed(context, "/mes_notifications"),
                    child: StreamBuilder<List<NotificationData>>(
                      stream: authProvider.getListNotificationAuth(authProvider.loginUserData.id!),
                      builder: (context, snap) {
                        int n = snap.hasData ? snap.data!.length : 0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: badges.Badge(
                            showBadge: n > 0,
                            badgeStyle: badges.BadgeStyle(badgeColor: colors.accent),
                            badgeContent: Text(n > 9 ? '9+' : '$n', style: TextStyle(fontSize: 8, color: colors.onAccent)),
                            child: Icon(Icons.notifications_none_rounded, color: colors.textPrimary, size: actionIconSize),
                          ),
                        );
                      },
                    ),
                  ),
                  // Search rapide créateurs / canaux
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CreatorCanalSearchPage()),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Icon(Icons.search_rounded, color: colors.textPrimary, size: actionIconSize),
                    ),
                  ),
                  Consumer<SoundProvider>(
                    builder: (context, soundProvider, _) => GestureDetector(
                      onTap: () => soundProvider.toggleSound(),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Icon(
                          soundProvider.isMuted ? Icons.volume_off : Icons.volume_up,
                          color: colors.primary,
                          size: actionIconSize,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _onTopBarRefreshTap,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6, right: 10),
                      child: Icon(Icons.refresh, color: colors.primary, size: actionIconSize),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      drawer: menu(context, width, MediaQuery.of(context).size.height),
      body: Column(
        children: [
          // ── Lignes 2 & 3 : glissement fluide au scroll ──
          AnimatedBuilder(
            animation: _headerCtrl,
            builder: (context, child) => ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: _headerCtrl.value,
                child: child,
              ),
            ),
            child: Container(
              color: colors.surface,
              child: Column(
                children: [
                  // ── Ligne 2 : Navigation principale ──
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: colors.border, width: 0.5)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MesInvitationsPage(context: context))),
                          child: StreamBuilder<int>(
                            stream: sharedInvitationsStream(),
                            initialData: _lastInvitations,
                            builder: (context, snap) {
                              int n = snap.hasData ? snap.data! : 0;
                              return _navItemWithLabel(
                                icon: Icons.group_outlined,
                                activeIcon: Icons.group,
                                label: l10n.navInvitations,
                                badge: n,
                                colors: colors,
                                size: navIconSize,
                              );
                            },
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/list_users_chat'),
                          child: StreamBuilder<int>(
                            stream: sharedMessagesStream(),
                            initialData: _lastMessages,
                            builder: (context, snap) {
                              int n = snap.hasData ? snap.data! : 0;
                              return _navItemWithLabel(
                                icon: Icons.chat_bubble_outline,
                                activeIcon: Icons.chat_bubble,
                                label: l10n.navMessages,
                                badge: n,
                                colors: colors,
                                size: navIconSize,
                              );
                            },
                          ),
                        ),
                        // Cartoon Cinéma à la place de Business (décision du propriétaire, 21/11/2026 ; Business reste dans le menu) :
                        // pastille rouge = épisodes sortis pas encore vus, pour tout le monde
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaHomePage(source: 'nav'))),
                          child: ValueListenableBuilder<int>(
                            valueListenable: CinemaHomePage.unseen,
                            builder: (context, n, _) => _navItemWithLabel(
                              icon: Icons.movie_filter_outlined,
                              activeIcon: Icons.movie_filter_rounded,
                              label: context.tr('Cinéma'),
                              badge: n,
                              colors: colors,
                              size: navIconSize,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => authProvider.checkAppVersionAndProceed(context, () async {
                            showCreateMenu(context);
                          }),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: colors.primary,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(color: colors.primary.withOpacity(0.30), blurRadius: 8, spreadRadius: 0.5),
                                  ],
                                ),
                                child: Icon(Icons.add, color: colors.onPrimary, size: navIconSize - 6),
                              ).animate(onPlay: (c) => c.repeat(reverse: true))
                                  .scaleXY(begin: 1.0, end: 1.07, duration: 1200.ms, curve: Curves.easeInOut),
                              const SizedBox(height: 2),
                              Text(l10n.navCreate, style: TextStyle(fontSize: 9, color: colors.textSecondary, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/videos'),
                          child: _navItemWithLabel(
                            icon: Icons.video_library_outlined,
                            activeIcon: Icons.video_library,
                            label: l10n.navVideos,
                            badge: 0,
                            colors: colors,
                            size: navIconSize,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizEtudeHubPage())),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.school_rounded, color: colors.navInactive, size: navIconSize),
                              const SizedBox(height: 2),
                              Text(context.tr('Quiz & Étude'), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 9, color: colors.textSecondary, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(context, '/list_live'),
                          child: StreamBuilder<int>(
                            stream: Provider.of<LiveProvider>(context, listen: false).getActiveLivesCountStream(),
                            builder: (context, snap) {
                              int n = snap.hasData ? snap.data! : 0;
                              return _navItemWithLabel(
                                icon: Icons.live_tv_outlined,
                                activeIcon: Icons.live_tv,
                                label: l10n.navLives,
                                badge: n,
                                colors: colors,
                                size: navIconSize,
                                activeColor: colors.danger,
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ── Ligne 3 : Onglets de filtres ──
                  Container(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: colors.border, width: 0.5)),
                    ),
                    child: TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      indicatorColor: colors.primary,
                      indicatorWeight: 2.5,
                      labelColor: colors.primary,
                      unselectedLabelColor: colors.textSecondary,
                      labelStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                      unselectedLabelStyle: const TextStyle(fontSize: 11),
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: l10n.tabHome),
                        Tab(text: context.tr('🕒 Récents')),
                        const Tab(child: ViralTabLabel()),
                        Tab(text: l10n.tabSport),
                        Tab(text: l10n.tabEvents),
                        Tab(text: context.tr('Actualités')),
                        Tab(text: l10n.tabDefi),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ── Feed ──
          Expanded(
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is ScrollUpdateNotification) {
                  // Ignorer les scrolls programmatiques (chargement de posts,
                  // prépend de contenu, layout) — dragDetails est null dans ce cas
                  if (notification.dragDetails == null) return false;

                  final delta = notification.scrollDelta ?? 0;
                  final pixels = notification.metrics.pixels;

                  // Toujours montrer en haut de la liste
                  if (pixels <= 0) {
                    _scrollAccum = 0;
                    if (_headerCtrl.value < 1.0) _headerCtrl.forward();
                    return false;
                  }

                  // Accumuler dans la direction courante, réinitialiser si changement
                  if (delta > 0) {
                    _scrollAccum = _scrollAccum > 0 ? _scrollAccum + delta : delta;
                  } else if (delta < 0) {
                    _scrollAccum = _scrollAccum < 0 ? _scrollAccum + delta : delta;
                  }

                  // Cacher après 25px de scroll bas continu
                  if (_scrollAccum > 25) {
                    _scrollAccum = 0;
                    if (_headerCtrl.value > 0.0) _headerCtrl.reverse();
                  // Montrer après 60px de scroll haut continu
                  } else if (_scrollAccum < -60) {
                    _scrollAccum = 0;
                    if (_headerCtrl.value < 1.0) _headerCtrl.forward();
                  }
                }
                return false;
              },
              child: TabBarView(
                controller: _tabController,
                children: _tabViewChildren,
              ),
            ),
          ),
        ],
      ),

      // bottomNavigationBar supprimé — navigation déplacée en haut (style Facebook)
      bottomNavigationBar: SizedBox.shrink(),
      // ancien code conservé en commentaire ci-dessous pour référence
      /*bottomNavigationBar: Container(
        height: 70,
        decoration: BoxDecoration(
          color: colors.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 15,
              offset: Offset(0, -2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            // Bouton Communauté
            GestureDetector(
              onTap: () async {
                Navigator.push(context, MaterialPageRoute(builder: (_) => MesInvitationsPage(context: context)));
              },
              child: StreamBuilder<int>(
                stream: sharedInvitationsStream(),
                            initialData: _lastInvitations,
                builder: (context, snapshot) {
                  int invitationCount = snapshot.hasData ? snapshot.data! : 0;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      badges.Badge(
                        showBadge: invitationCount > 0,
                        badgeStyle: badges.BadgeStyle(
                          badgeColor: colors.accent,
                        ),
                        badgeContent: Text(
                          invitationCount > 9 ? '9+' : '$invitationCount',
                          style: TextStyle(fontSize: 9, color: colors.onAccent),
                        ),
                        child: Icon(Icons.group, color: colors.textPrimary, size: 26),
                      ),
                      SizedBox(height: 4),
                      Text(AppLocalizations.of(context).navInvitations, style: TextStyle(color: colors.textPrimary, fontSize: 10)),
                    ],
                  );
                },
              ),
            ),
            // Bouton Messages
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, '/list_users_chat'),
              child: StreamBuilder<int>(
                stream: sharedMessagesStream(),
                            initialData: _lastMessages,
                builder: (context, snapshot) {
                  int messageCount = snapshot.hasData ? snapshot.data! : 0;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      badges.Badge(
                        showBadge: messageCount > 0,
                        badgeStyle: badges.BadgeStyle(badgeColor: colors.accent),
                        badgeContent: Text(
                          messageCount > 9 ? '9+' : '$messageCount',
                          style: TextStyle(fontSize: 9, color: colors.onAccent),
                        ),
                        child: Icon(Icons.chat_bubble_outline, color: colors.info, size: 26),
                      ),
                      SizedBox(height: 4),
                      Text(AppLocalizations.of(context).navMessages, style: TextStyle(color: colors.textPrimary, fontSize: 10)),
                    ],
                  );
                },
              ),
            ),
            // Bouton Créer central
            GestureDetector(
              onTap: () {

                authProvider.checkAppVersionAndProceed(context, () async {
               showCreateMenu(context);

                });
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(color: colors.primary.withOpacity(0.4), blurRadius: 10, spreadRadius: 2, offset: Offset(0, 3)),
                  ],
                ),
                child: Icon(Icons.add, color: colors.onPrimary, size: 30),
              ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scaleXY(
                    begin: 1.0,
                    end: 1.08,
                    duration: 1200.ms,
                    curve: Curves.easeInOut,
                  ),
            ),
            // Bouton Vidéos
            GestureDetector(
              onTap: () {
                Navigator.pushNamed(context, '/videos');
                // Navigator.pushNamed(context, '/list_live');

                // authProvider.checkAppVersionAndProceed(context, () async {
                //   Navigator.pushNamed(context, '/videos');
                //
                // });
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  badges.Badge(
                    showBadge: false,
                    badgeStyle: badges.BadgeStyle(badgeColor: colors.accent),
                    badgeContent: Text('9+', style: TextStyle(fontSize: 8, color: colors.onAccent)),
                    child: Icon(Icons.video_library, color: colors.textPrimary, size: 26),
                  ),
                  SizedBox(height: 4),
                  Text(AppLocalizations.of(context).navVideos, style: TextStyle(color: colors.textPrimary, fontSize: 10)),
                ],
              ),
            ),
            // Bouton Menu

            GestureDetector(
              onTap: () {

                Navigator.pushNamed(context, '/list_live');
              },
              child: StreamBuilder<int>(
                stream: Provider.of<LiveProvider>(context, listen: false).getActiveLivesCountStream(),
                builder: (context, snapshot) {
                  int liveCount = snapshot.hasData ? snapshot.data! : 0;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      badges.Badge(
                        showBadge: liveCount > 0,
                        badgeStyle: badges.BadgeStyle(badgeColor: colors.accent),
                        badgeContent: Text(
                          liveCount > 9 ? '9+' : '$liveCount',
                          style: TextStyle(fontSize: 9, color: colors.onAccent),
                        ),
                        child: Icon(Icons.live_tv, color: Colors.red, size: 26),
                      ),
                      SizedBox(height: 4),
                      Text('Lives', style: TextStyle(color: colors.textPrimary, fontSize: 10)),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),*/
    );
  }

  // 🔥 Renvoie la clé d'état du feed correspondant à l'onglet actuellement
  // affiché (Looks récents / Découvrir / Looks populaires), ou null si
  // l'onglet courant n'a pas de feed avec actions filtre/actualiser.
  GlobalKey? get _activeFeedKey {
    switch (_tabController?.index ?? 0) {
      case 0:
        return _looksRecentKey;
      case 4:
        return _discoverKey;
      default:
        return null;
    }
  }

  // 🔥 Déclenche le filtre pays de l'onglet actif depuis la barre du haut
  // 🔥 Déclenche le rafraîchissement de l'onglet actif depuis la barre du haut
  void _showLanguagePicker(BuildContext context, LocaleProvider localeProvider) {
    final colors = AppColors.of(context);
    final l10n = AppLocalizations.of(context);
    showResponsiveBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (context) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
            child: Column(
              mainAxisSize: MainAxisSize.max,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    l10n.langChoose,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colors.textPrimary),
                  ),
                ),
                Expanded(
                  child: ListView(
                    shrinkWrap: true,
                    children: kSupportedLocales.entries.map((entry) {
                      final code = entry.key;
                      final label = entry.value;
                      final isSelected = localeProvider.locale.languageCode == code;
                      return ListTile(
                        title: Text(label, style: TextStyle(color: colors.textPrimary)),
                        trailing: isSelected ? Icon(Icons.check, color: colors.primary) : null,
                        onTap: () {
                          localeProvider.setLocale(Locale(code));
                          Navigator.pop(context);
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onTopBarRefreshTap() {
    final state = _activeFeedKey?.currentState;
    if (state != null) {
      (state as dynamic).refreshFeed();
    } else {
      _initializeFeedService();
    }
  }

  Future<void> _clearCacheAndRefresh(BuildContext drawerCtx) async {
    Navigator.pop(drawerCtx);
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().where((k) => k.startsWith('feed_cache_')).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
    // Relance le feed depuis le réseau
    final state = _activeFeedKey?.currentState;
    if (state != null) {
      (state as dynamic).refreshFeed();
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.tr('Cache vidé — rechargement des posts en cours…')),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  void _onLogoTap() {
    final state = _activeFeedKey?.currentState;
    if (state != null) {
      (state as dynamic).scrollToTop();
    }
  }

  // ── Widget helper : icône de navigation avec label et badge (barre nav principale) ──
  Widget _navItemWithLabel({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    required int badge,
    required AppColors colors,
    required double size,
    Color? activeColor,
  }) {
    final color = activeColor ?? colors.navInactive;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        badges.Badge(
          showBadge: badge > 0,
          badgeStyle: badges.BadgeStyle(badgeColor: colors.badgeFill, padding: const EdgeInsets.all(3)),
          badgeContent: Text(badge > 9 ? '9+' : '$badge', style: TextStyle(fontSize: 8, color: colors.onBadge, fontWeight: FontWeight.w700)),
          child: Icon(badge > 0 ? activeIcon : icon, color: color, size: size),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 9, color: colors.textSecondary, fontWeight: FontWeight.w500),
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  // ===========================================================================
  // RESPONSIVE — WIDE LAYOUT (Tablet ≥ 576px / Desktop > 992px)
  // ===========================================================================

  /// Enfants du TabBarView — partagés par le layout mobile et wide.
  List<Widget> get _tabViewChildren => [
    LooksPage(type: TabBarType.LOOKS.name, feedKey: _looksRecentKey),
    const RecentPostsView(), // Récents : s'affiche dans l'onglet, sur cet écran
    const SizedBox.shrink(), // Viral → push page dédiée
    const SizedBox.shrink(), // Sport → push page dédiée
    HomeConstPostTypePage(key: _discoverKey, type: TabBarType.EVENEMENT.name, sortType: 'recent'),
    const SizedBox.shrink(), // Découverte → push page dédiée
    const SizedBox.shrink(), // Défis → push page dédiée
  ];

  /// Scaffold principal pour tablette et desktop.
  Widget _buildWideScaffold(
    BuildContext context,
    AppColors colors,
    AppLocalizations l10n,
    double width,
    double navIconSize,
    double actionIconSize,
  ) {
    final isDesktop = AppLayout.isDesktop(context);
    final sidebarW = isDesktop ? AppLayout.sidebarWidth : AppLayout.sidebarNarrowWidth;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: colors.background,
      // Même menu que sur téléphone (avant : aucun menu, « Paramètres » n'ouvrait rien)
      drawer: menu(context, width, MediaQuery.of(context).size.height),
      body: SafeArea(
        child: Row(
          children: [
            // ── Sidebar gauche ──────────────────────────────────────────
            SizedBox(
              width: sidebarW,
              child: _buildDesktopSidebar(context, colors, l10n, isDesktop),
            ),
            // ── Zone principale (TopBar + Tabs + Feed) ──────────────────
            Expanded(
              child: Column(
                children: [
                  _buildDesktopTopBar(context, colors, l10n, actionIconSize),
                  if (_desktopSection == null) _buildDesktopTabBar(colors, l10n),
                  Expanded(
                    child: _desktopSection != null
                        ? _buildDesktopSectionView(colors)
                        : TabBarView(
                            controller: _tabController,
                            children: _tabViewChildren,
                          ),
                  ),
                ],
              ),
            ),
            // ── Panneau droit (desktop uniquement) ──────────────────────
            if (isDesktop) _buildDesktopRightPanel(context, colors),
          ],
        ),
      ),
    );
  }

  /// Affiche une section inline (back + titre + contenu) dans la colonne centrale.
  Widget _buildDesktopSectionView(AppColors colors) {
    return Column(
      children: [
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.border, width: 0.5)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _clearDesktopSection,
                color: colors.textPrimary,
              ),
              const SizedBox(width: 4),
              Text(
                _desktopSectionTitle ?? '',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
        Expanded(child: _desktopSection!),
      ],
    );
  }

  /// Sidebar gauche : logo, profil, navigation, bouton créer.
  Widget _buildDesktopSidebar(
    BuildContext context,
    AppColors colors,
    AppLocalizations l10n,
    bool wide,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(right: BorderSide(color: colors.border, width: 0.5)),
      ),
      child: Column(
        children: [
          // Menu + logo (le menu complet s'ouvre comme sur téléphone)
          Container(
            height: AppLayout.topBarHeight,
            padding: EdgeInsets.symmetric(horizontal: wide ? 4 : 0),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border, width: 0.5)),
            ),
            child: Row(
              mainAxisAlignment: wide ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Menu',
                  icon: Icon(Icons.menu, color: colors.textPrimary, size: 22),
                  onPressed: () => _scaffoldKey.currentState?.openDrawer(),
                ),
                if (wide)
                  GestureDetector(
                    onTap: _onLogoTap,
                    child: Text(
                      'Afrolook',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: colors.primary,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Profil (desktop large uniquement)
          if (wide)
            InkWell(
              onTap: () => Navigator.pushNamed(context, '/home_profile_user'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundImage: NetworkImage(authProvider.loginUserData.imageUrl ?? ''),
                      onBackgroundImageError: (_, __) {},
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PseudoTag(label: '@${authProvider.loginUserData.pseudo ?? ''}',
                            style: TextStyle(fontSize: 12, color: colors.textPrimary, fontWeight: FontWeight.w600),
                            overflow: TextOverflow.ellipsis),
                          Text(
                            context.tr('Voir mon profil'),
                            style: TextStyle(fontSize: 10, color: colors.primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (wide) Divider(color: colors.border, height: 1),
          // Navigation
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  // Raccourcis portefeuille (comme en haut du menu mobile)
                  _sidebarWalletShortcuts(context, colors, wide),
                  Divider(color: colors.border, height: 12),
                  _sidebarItem(
                    context: context,
                    icon: Icons.home_outlined,
                    label: l10n.tabHome,
                    onTap: () {},
                    wide: wide,
                    colors: colors,
                    isActive: true,
                  ),
                  // Invitations
                  StreamBuilder<int>(
                    stream: sharedInvitationsStream(),
                            initialData: _lastInvitations,
                    builder: (context, snap) => _sidebarItem(
                      context: context,
                      icon: Icons.group_outlined,
                      label: l10n.navInvitations,
                      onTap: () => _setDesktopSection(MesInvitationsPage(context: context), l10n.navInvitations),
                      wide: wide,
                      colors: colors,
                      badge: snap.data ?? 0,
                    ),
                  ),
                  // Messages
                  StreamBuilder<int>(
                    stream: sharedMessagesStream(),
                            initialData: _lastMessages,
                    builder: (context, snap) => _sidebarItem(
                      context: context,
                      icon: Icons.chat_bubble_outline,
                      label: l10n.navMessages,
                      onTap: () => _setDesktopSection(const ListUserChatsOptimized(), l10n.navMessages),
                      wide: wide,
                      colors: colors,
                      badge: snap.data ?? 0,
                      iconColor: colors.info,
                    ),
                  ),
                  // Business
                  if (!kIsAppleStore) _sidebarItem(
                    context: context,
                    icon: Icons.business_center_outlined,
                    label: 'Business',
                    onTap: () => _setDesktopSection(DashboardContentScreen(), 'Business'),
                    wide: wide,
                    colors: colors,
                    iconColor: const Color(0xFFFFD400),
                  ),
                  // Vidéos
                  _sidebarItem(
                    context: context,
                    icon: Icons.video_library_outlined,
                    label: l10n.navVideos,
                    onTap: () => Navigator.pushNamed(context, '/videos'),
                    wide: wide,
                    colors: colors,
                  ),
                  // Étude : parcours scolaire, diplômes et attestations
                  _sidebarItem(
                    context: context,
                    icon: Icons.school_rounded,
                    label: context.tr('Quiz & Étude'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuizEtudeHubPage())),
                    wide: wide,
                    colors: colors,
                    iconColor: colors.primary,
                  ),
                  // Boutique et commandes
                  if (!kIsAppleStore)
                    _sidebarItem(
                      context: context,
                      icon: Icons.store_mall_directory,
                      label: context.tr('Boutique'),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeAfroshopPage(title: ''))),
                      wide: wide,
                      colors: colors,
                      iconColor: colors.primary,
                    ),
                  OrdersTodoScope(builder: (_, todoOrders) => _sidebarItem(
                    context: context,
                    icon: Icons.shopping_bag_outlined,
                    label: context.tr('Mes commandes'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LiveShopOrdersPage())).then((_) => OrdersTodo.refresh(force: true)),
                    badge: todoOrders,
                    wide: wide,
                    colors: colors,
                    iconColor: colors.primary,
                  )),
                  // Musique
                  _sidebarItem(
                    context: context,
                    icon: Icons.library_music_rounded,
                    label: context.tr('Musique'),
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MusicPage())),
                    wide: wide,
                    colors: colors,
                    iconColor: const Color(0xFFE91E63),
                  ),
                  // Lives
                  StreamBuilder<int>(
                    stream: Provider.of<LiveProvider>(context, listen: false).getActiveLivesCountStream(),
                    builder: (context, snap) => _sidebarItem(
                      context: context,
                      icon: Icons.live_tv_outlined,
                      label: l10n.navLives,
                      onTap: () => _setDesktopSection(LiveListPage(), l10n.navLives),
                      wide: wide,
                      colors: colors,
                      badge: snap.data ?? 0,
                      iconColor: colors.danger,
                    ),
                  ),
                  if (wide) ...[
                    Divider(color: colors.border, height: 16),
                    _sidebarItem(
                      context: context,
                      icon: Icons.settings_outlined,
                      label: l10n.navSettings,
                      onTap: () => _scaffoldKey.currentState?.openDrawer(),
                      wide: wide,
                      colors: colors,
                    ),
                  ],
                ],
              ),
            ),
          ),
          // Bouton Créer
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 14 : 8,
              vertical: 12,
            ),
            child: GestureDetector(
              onTap: () => authProvider.checkAppVersionAndProceed(context, () async {
                showCreateMenu(context);
              }),
              child: Container(
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colors.primary, colors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(color: colors.primary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3)),
                  ],
                ),
                child: Center(
                  child: wide
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add, color: colors.onPrimary, size: 18),
                            const SizedBox(width: 6),
                            Text(l10n.navCreate, style: TextStyle(color: colors.onPrimary, fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        )
                      : Icon(Icons.add, color: colors.onPrimary, size: 22),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Item de navigation pour la sidebar wide/narrow.
  Widget _sidebarItem({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required bool wide,
    required AppColors colors,
    Color? iconColor,
    int badge = 0,
    bool isActive = false,
  }) {
    final color = isActive ? colors.primary : (iconColor ?? colors.textPrimary);
    final Widget iconWidget = badges.Badge(
      showBadge: badge > 0,
      badgeStyle: badges.BadgeStyle(badgeColor: colors.accent, padding: const EdgeInsets.all(3)),
      badgeContent: Text(badge > 9 ? '9+' : '$badge', style: TextStyle(fontSize: 7, color: colors.onAccent)),
      child: Icon(icon, color: color, size: 22),
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: wide ? 8 : 4, vertical: 2),
        padding: wide
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 10)
            : const EdgeInsets.symmetric(vertical: 10),
        decoration: isActive
            ? BoxDecoration(
                color: colors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              )
            : null,
        child: wide
            ? Row(children: [
                iconWidget,
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      color: isActive ? colors.primary : colors.textPrimary,
                      fontWeight: isActive ? FontWeight.w600 : FontWeight.normal,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ])
            : Center(child: iconWidget),
      ),
    );
  }

  /// TopBar horizontale pour desktop/tablette (remplace les lignes 1+2 de l'AppBar mobile).
  /// Barre du haut (ordinateur) : mêmes actions que l'en-tête du téléphone.
  /// Le menu ☰ et le logo sont en haut de la barre latérale ; langue, thème et profil sont dans le menu.
  Widget _buildDesktopTopBar(
    BuildContext context,
    AppColors colors,
    AppLocalizations l10n,
    double actionIconSize,
  ) {
    Widget action(Widget child, VoidCallback onTap, String tooltip) => Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(20),
            child: Padding(padding: const EdgeInsets.all(8), child: child),
          ),
        );

    return Container(
      height: AppLayout.topBarHeight,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Spacer(),
          // Notifications
          StreamBuilder<List<NotificationData>>(
            stream: authProvider.getListNotificationAuth(authProvider.loginUserData.id!),
            builder: (context, snap) {
              final n = snap.hasData ? snap.data!.length : 0;
              return action(
                badges.Badge(
                  showBadge: n > 0,
                  badgeStyle: badges.BadgeStyle(badgeColor: colors.accent),
                  badgeContent: Text(n > 9 ? '9+' : '$n', style: TextStyle(fontSize: 8, color: colors.onAccent)),
                  child: Icon(Icons.notifications_none_rounded, color: colors.textPrimary, size: actionIconSize),
                ),
                () => Navigator.pushNamed(context, '/mes_notifications'),
                l10n.navNotifications,
              );
            },
          ),
          // Recherche créateurs / canaux
          action(
            Icon(Icons.search_rounded, color: colors.textPrimary, size: actionIconSize),
            () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorCanalSearchPage())),
            context.tr('Rechercher'),
          ),
          // Son
          Consumer<SoundProvider>(
            builder: (_, sp, __) => action(
              Icon(sp.isMuted ? Icons.volume_off : Icons.volume_up, color: colors.primary, size: actionIconSize),
              sp.toggleSound,
              sp.isMuted ? context.tr('Activer le son') : context.tr('Couper le son'),
            ),
          ),
          // Actualiser
          action(
            Icon(Icons.refresh, color: colors.primary, size: actionIconSize),
            _onTopBarRefreshTap,
            context.tr('Actualiser'),
          ),
        ],
      ),
    );
  }

  /// Barre d'onglets (ligne 3 du mobile, identique sur wide).
  Widget _buildDesktopTabBar(AppColors colors, AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.border, width: 0.5)),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: colors.primary,
        indicatorWeight: 2.5,
        labelColor: colors.primary,
        unselectedLabelColor: colors.textSecondary,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        tabAlignment: TabAlignment.start,
        tabs: [
          Tab(text: l10n.tabHome),
          Tab(text: context.tr('🕒 Récents')),
          const Tab(child: ViralTabLabel()),
          Tab(text: l10n.tabSport),
          Tab(text: l10n.tabEvents),
          Tab(text: context.tr('Actualités')),
          Tab(text: l10n.tabDefi),
        ],
      ),
    );
  }

  /// Panneau droit persistant (desktop > 992px) — suggestions, tendances.
  /// Panneau droit — miroir du menu() drawer, adapté en liste scrollable.
  Widget _buildDesktopRightPanel(BuildContext context, AppColors colors) {
    final l10n = AppLocalizations.of(context);
    return Container(
      width: AppLayout.rightPanelWidth,
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(left: BorderSide(color: colors.border, width: 0.5)),
      ),
      child: Column(
        children: [
          // ── En-tête profil ──────────────────────────────────────────
          GestureDetector(
            onTap: () => Navigator.pushNamed(context, '/home_profile_user'),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              decoration: BoxDecoration(
                color: colors.background,
                border: Border(bottom: BorderSide(color: colors.border, width: 0.5)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundImage: NetworkImage(authProvider.loginUserData.imageUrl ?? ''),
                    onBackgroundImageError: (_, __) {},
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: PseudoTag(label: '@${authProvider.loginUserData.pseudo ?? ''}',
                                style: TextStyle(color: colors.textPrimary, fontWeight: FontWeight.bold, fontSize: 13),
                                overflow: TextOverflow.ellipsis),
                            ),
                            const SizedBox(width: 4),
                            UserBadgeWidget(user: authProvider.loginUserData, size: 13),
                          ],
                        ),
                        Text(
                          authProvider.loginUserData.userPays?.name ?? '',
                          style: TextStyle(color: colors.textSecondary, fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.textSecondary, size: 16),
                ],
              ),
            ),
          ),

          // ── Liste menu scrollable ───────────────────────────────────
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 6),
              children: [

                // ── Réseaux sociaux ──────────────────────────────────
                _rpSection(colors, 'Réseaux'),
                _rpItem(context, colors, icon: Icons.group,                                label: l10n.menuFriends,        onTap: () => _setDesktopSection(Amis(), l10n.menuFriends)),
                _rpItem(context, colors, icon: Icons.search,                               label: l10n.menuSearchUsers,    onTap: () => _setDesktopSection(AddListAmis(), l10n.menuSearchUsers)),
                _rpItem(context, colors, icon: Icons.notifications_none_rounded,           label: l10n.navNotifications,    onTap: () => _setDesktopSection(MesNotification(), l10n.navNotifications)),
                _rpItem(context, colors, icon: Icons.chat_bubble_outline,                  label: l10n.navMessages,        onTap: () => _setDesktopSection(const ListUserChatsOptimized(), l10n.navMessages)),

                // ── Mon contenu ──────────────────────────────────────
                _rpSection(colors, 'Mon contenu'),
                _rpItem(context, colors, icon: Icons.supervised_user_circle,               label: l10n.menuProfile,        onTap: () => Navigator.pushNamed(context, '/home_profile_user')),
                _rpItem(context, colors, icon: Icons.bookmark_outlined,                    label: l10n.menuFavorites,       onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => FavoritePostsPage()))),
                _rpItem(context, colors, icon: Icons.history_toggle_off_sharp,             label: l10n.menuMyChroniques,    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MyChroniquesPage()))),
                _rpItem(context, colors, icon: FontAwesome.tv,                             label: l10n.menuMyLives,         onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserLivesPage()))),

                // ── Business & Monétisation ──────────────────────────
                _rpSection(colors, 'Business'),
                if (!kIsAppleStore) _rpItem(context, colors, icon: Icons.play_lesson_outlined, iconColor: const Color(0xFFFFD400), label: context.tr('Contenu Business'), onTap: () => _setDesktopSection(DashboardContentScreen(), 'Business')),
                _rpItem(context, colors, icon: Icons.account_balance_wallet_rounded, label: context.tr('Mon portefeuille'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MonetisationPage()))),
                _rpItem(context, colors, icon: Icons.school_rounded, label: context.tr('Tous les tutoriels'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TutoListPage()))),

                // ── Découverte ───────────────────────────────────────
                _rpSection(colors, 'Découverte'),
                _rpItem(context, colors, icon: Icons.movie_filter_rounded, iconColor: const Color(0xFFFFD400), label: context.tr('Cartoon Cinéma'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CinemaHomePage(source: 'menu')))),
                _rpItem(context, colors, icon: Entypo.trophy,                              label: l10n.menuTopStars,        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UserClassement()))),
                _rpItem(context, colors, icon: FontAwesome.forumbee,                       label: l10n.menuCanaux,          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CanalListPage(isUserCanals: false)))),
                if (!kIsAppleStore) _rpItem(context, colors, icon: Icons.store_mall_directory,                 label: l10n.menuAfroshopMarket,  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HomeAfroshopPage(title: '')))),
                _rpItem(context, colors, icon: Icons.settings_outlined,                    label: l10n.menuServicesJobs,    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => UserServiceListPage()))),

                // ── Paramètres & Divers ──────────────────────────────
                _rpSection(colors, 'Paramètres'),
                // Thème
                Consumer<ThemeProvider>(
                  builder: (_, tp, __) => _rpItemWidget(
                    context: context,
                    colors: colors,
                    icon: colors.isDark ? Icons.dark_mode : Icons.light_mode,
                    label: colors.isDark ? l10n.menuDarkMode : l10n.menuLightMode,
                    onTap: tp.toggleTheme,
                    trailing: Switch(
                      value: tp.themeMode == ThemeMode.dark,
                      activeColor: colors.primary,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (_) => tp.toggleTheme(),
                    ),
                  ),
                ),
                // Langue
                Consumer<LocaleProvider>(
                  builder: (_, lp, __) => _rpItemWidget(
                    context: context,
                    colors: colors,
                    icon: Icons.language,
                    label: l10n.menuLanguage,
                    onTap: () => _showLanguagePicker(context, lp),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.surfaceVariant,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colors.primary),
                      ),
                      child: Text(
                        kSupportedLocales[lp.locale.languageCode] ?? '🇫🇷',
                        style: TextStyle(fontSize: 11, color: colors.primary, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
                _rpItem(context, colors, icon: Icons.info_outline,                         label: l10n.menuNewsInfo,        onTap: () => Navigator.pushNamed(context, '/app_info')),
                _rpItem(context, colors, icon: Icons.contact_mail,                         label: l10n.menuContacts,        onTap: () => Navigator.pushNamed(context, '/contact')),
                _rpItem(context, colors, icon: Icons.smartphone,                           label: l10n.menuShareApp,        onTap: () => showShareAppSheet(context)),

                const SizedBox(height: 8),
                Divider(color: colors.border),

                // ── Déconnexion ──────────────────────────────────────
                _rpItem(context, colors,
                  icon: Icons.exit_to_app,
                  iconColor: colors.danger,
                  label: l10n.menuLogout,
                  labelColor: colors.danger,
                  onTap: () => authProvider.logout(context),
                ),
                _rpItem(context, colors,
                  icon: Icons.delete_forever_rounded,
                  iconColor: colors.danger,
                  label: context.tr('Supprimer mon compte'),
                  labelColor: colors.danger,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AccountDeletionPage())),
                ),

                // ── Version ─────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 16),
                  child: Text(
                    'v$_appVersion${_shorebirdPatch != null ? ' · patch $_shorebirdPatch' : ''}',
                    style: TextStyle(color: colors.textSecondary, fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Section header dans le panneau droit.
  // ── Menu latéral (mobile) ─────────────────────────────────────────────────

  /// Titre de section du menu (liste dépliée, sans sections repliables).
  Widget _dSection(AppColors colors, String title) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
        child: Text(context.tr(title).toUpperCase(),
            style: TextStyle(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.0)),
      );

  /// Entrée du menu : ferme le menu puis exécute [onTap] (sauf si [closeDrawer] = false).
  Widget _dItem(
    BuildContext context,
    AppColors colors, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? labelColor,
    bool bold = false,
    bool closeDrawer = true,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: () {
        if (closeDrawer) Navigator.pop(context);
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 21, color: iconColor ?? colors.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.5,
                  color: labelColor ?? colors.textPrimary,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  /// Raccourcis portefeuille de la barre latérale (tablette et ordinateur) :
  /// libellés en version large, icônes avec info-bulle en version étroite.
  Widget _sidebarWalletShortcuts(BuildContext context, AppColors colors, bool wide) {
    final coins = authProvider.loginUserData.giftCoinsBalance ?? 0;
    Widget item(IconData icon, String label, String tooltip, Color color, Widget Function() page) {
      final tile = _sidebarItem(
        context: context,
        icon: icon,
        label: label,
        iconColor: color,
        wide: wide,
        colors: colors,
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page())),
      );
      return wide ? tile : Tooltip(message: tooltip, child: tile);
    }

    return Column(children: [
      item(Icons.account_balance_wallet_rounded, '${context.tr('Portefeuille')} · ${TxAmount.fmt(coins)}',
          context.tr('Portefeuille ({n} pièces)', {'n': TxAmount.fmt(coins)}), colors.primary, () => MonetisationPage()),
      item(Icons.add_circle_rounded, context.tr('Recharger'), context.tr('Recharger des pièces'), colors.supportAccent,
          () => CoinRechargeScreen()),
      item(Icons.north_east_rounded, context.tr('Retirer'), context.tr('Retirer mes gains'), colors.warning,
          () => UserDemandeRetraitPage()),
    ]);
  }

  /// Raccourcis en haut du menu : Portefeuille (solde de pièces), Recharger, Retirer.
  Widget _drawerShortcuts(BuildContext context, AppColors colors) {
    final coins = authProvider.loginUserData.giftCoinsBalance ?? 0;
    Widget tile(IconData icon, String title, String subtitle, Color color, Widget Function() page) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (_) => page()));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
            ),
            child: Column(
              children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(height: 4),
                Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: colors.textPrimary)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: colors.textSecondary)),
              ],
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Row(
        children: [
          tile(Icons.account_balance_wallet_rounded, context.tr('Portefeuille'), context.tr('{n} pièces', {'n': TxAmount.fmt(coins)}),
              colors.primary, () => MonetisationPage()),
          const SizedBox(width: 8),
          tile(Icons.add_circle_rounded, context.tr('Recharger'), context.tr('Acheter des pièces'), colors.supportAccent,
              () => CoinRechargeScreen()),
          const SizedBox(width: 8),
          tile(Icons.north_east_rounded, context.tr('Retirer'), context.tr('Mes gains'), colors.warning,
              () => UserDemandeRetraitPage()),
        ],
      ),
    );
  }

  Widget _rpSection(AppColors colors, String title) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
    child: Text(context.tr(title), style: TextStyle(color: colors.textSecondary, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
  );

  /// Item simple (icône + label + flèche) dans le panneau droit.
  Widget _rpItem(
    BuildContext context,
    AppColors colors, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? iconColor,
    Color? labelColor,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor ?? colors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: 13, color: labelColor ?? colors.textPrimary, fontWeight: FontWeight.w500),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.chevron_right, size: 14, color: colors.textSecondary),
          ],
        ),
      ),
    );
  }

  /// Item avec widget trailing personnalisé (switch, badge...).
  Widget _rpItemWidget({
    required BuildContext context,
    required AppColors colors,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Widget trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 20, color: colors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: TextStyle(fontSize: 13, color: colors.textPrimary, fontWeight: FontWeight.w500)),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
