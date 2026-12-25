import 'package:afrotok/services/ads_engine_service.dart';
import 'ad_actions.dart';
import 'brand_ad_widgets.dart';
import '../../services/afrolook_ads_pool.dart';
import '../../ads/ad_gate.dart';
import 'dart:async';
import 'dart:math';
import 'package:video_player/video_player.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:afrotok/services/api/regie_api.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/model_data.dart';
import '../../providers/authProvider.dart';
import '../../providers/sound_provider.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../../services/ad_preload_service.dart';
import '../../services/ad_rotation_service.dart';
import '../../services/media_cache_service.dart';
import '../../services/utils/abonnement_utils.dart';
import '../user/userAbonnementPage.dart';
import '../postDetails.dart';
import '../post_video_format_tel_details.dart';
import '../user/otherUser/otherUser.dart';
import '../canaux/detailsCanal.dart';
import '../chat/group/group_info_page.dart';
import '../chat/group/group_chat_page.dart';
import 'package:afrotok/pages/component/consoleWidget.dart';
import '../../theme/app_colors.dart';
import 'package:afrotok/utils/responsive_sheet.dart';

/// Bannière pub inline affichant un post pub Afrolook (interne).
/// Masquée pour Premium, Gold et Admin.
/// Utilise les pubs préchargées depuis authProvider.advertisements.
class AfrolookInlineAd extends StatefulWidget {
  /// [compact] : format bannière horizontal (pour pages détails).
  /// [compact] = false (défaut) : format carte verticale (feed).
  /// [banner] : format bannière de la maquette (F) : détail d'une publication, musique, groupes.
  const AfrolookInlineAd({Key? key, this.compact = false, this.banner = false, this.muted = false}) : super(key: key);
  final bool compact;
  /// Pages de détail des publications et des vidéos : la pub démarre SANS son (demandé le 25/12/2026) ; le bouton du coin le remet.
  final bool muted;
  final bool banner;

  @override
  State<AfrolookInlineAd> createState() => _AfrolookInlineAdState();
}

class _AfrolookInlineAdState extends State<AfrolookInlineAd> with TickerProviderStateMixin {
  Map<String, dynamic>? _adData;
  String? _lastAdId;
  bool _viewRecorded = false;
  Timer? _rotationTimer;
  VideoPlayerController? _adVideoController;
  /// Son des pubs vidéo : TOUJOURS activé au départ, même si le son des autres vidéos est coupé (décision du propriétaire, 19/11/2026).
  double get _adVolume => widget.muted ? 0 : 1;
  bool _adVideoInitialized = false;
  /// Pub visible à plus de moitié : la vidéo ne joue (avec le son) que dans ce cas (19/11/2026 ; avant, elle tournait aussi hors de l'écran, sans son).
  bool _adVisible = false;
  bool _isCtaLoading = false;
  int? _liveFollowers;
  late final String _slot;   // un emplacement par position : voir AdsEngineService.nextSlot

  late AnimationController _bounceCtrl;
  late Animation<double> _bounceOffset;
  late Animation<double> _bounceScale;

  @override
  void initState() {
    super.initState();
    _slot = AdsEngineService.nextSlot(widget.banner ? 'banner' : (widget.compact ? 'compact' : 'feed'));
    _bounceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();

    _bounceOffset = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0,  end: -9.0), weight: 7),
      TweenSequenceItem(tween: Tween(begin: -9.0, end: -2.0), weight: 6),
      TweenSequenceItem(tween: Tween(begin: -2.0, end: -6.0), weight: 4),
      TweenSequenceItem(tween: Tween(begin: -6.0, end:  0.0), weight: 5),
      TweenSequenceItem(tween: ConstantTween(0.0),             weight: 78),
    ]).animate(_bounceCtrl);

    _bounceScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0,  end: 1.06), weight: 7),
      TweenSequenceItem(tween: Tween(begin: 1.06, end: 1.02), weight: 6),
      TweenSequenceItem(tween: Tween(begin: 1.02, end: 1.04), weight: 4),
      TweenSequenceItem(tween: Tween(begin: 1.04, end: 1.0),  weight: 5),
      TweenSequenceItem(tween: ConstantTween(1.0),             weight: 78),
    ]).animate(_bounceCtrl);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pickAd();
      _rotationTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        _pickAd(rotate: true);
      });
    });
  }

  @override
  void dispose() {
    _bounceCtrl.dispose();
    _rotationTimer?.cancel();
    _releaseAdController();
    super.dispose();
  }

  void _pickAd({bool rotate = false}) {
    final auth = Provider.of<UserAuthProvider>(context, listen: false);
    final ads = auth.advertisements;
    if (ads.isEmpty) return;

    // Rotation équitable : chaque appel réclame le prochain index global.
    // Deux bannières adjacentes voient toujours des pubs différentes.
    final idx = AdRotationService.instance.claimNext(ads.length);
    final picked = ads[idx];
    final newId = (picked['ad'] as Map<String, dynamic>?)?['id'];
    if (!rotate && newId == _lastAdId && ads.length > 1) return;

    _lastAdId = newId;
    _viewRecorded = false;
    _liveFollowers = null;
    if (mounted) setState(() { _adData = picked; _adVideoInitialized = false; });
    if (picked['isEntityBoost'] == true) _fetchLiveFollowers(picked);
    _recordView(picked);
    _initAdVideo(picked, auth);
  }

  Future<void> _fetchLiveFollowers(Map<String, dynamic> adData) async {
    try {
      final ad = Advertisement.fromJson(adData['ad'] as Map<String, dynamic>);
      if (ad.ownerId?.isEmpty != false) return;
      int? count;
      switch (ad.ownerType) {
        case 'canal':
          count = (await RegieApi.getMap('/channels/${ad.ownerId}'))['followers_count'] as int?;
          break;
        case 'group':
          count = (await RegieApi.getMap('/groups/${ad.ownerId}'))['member_count'] as int?;
          break;
        default:
          final u = await RegieApi.getMap('/users/${ad.ownerId}');
          count = (u['followers_count'] ?? u['followers']) as int?;
      }
      if (mounted && count != null) setState(() => _liveFollowers = count);
    } catch (_) {}
  }

  /// La pub joue avec le son seulement quand elle est visible : pendant ce temps les autres vidéos et la musique se taisent ([AdSoundFocus]).
  void _syncAdSound() {
    final c = _adVideoController;
    if (c == null) return;
    if (_adVisible && c.value.isInitialized && c.value.volume > 0) {
      AdSoundFocus.hold(c);
    } else {
      AdSoundFocus.release(c);
    }
  }

  void _onAdVisibility(VisibilityInfo info) {
    if (!mounted) return;
    final visible = info.visibleFraction > 0.5;
    if (visible == _adVisible) return;
    _adVisible = visible;
    final c = _adVideoController;
    if (c != null && c.value.isInitialized) visible ? c.play() : c.pause();
    _syncAdSound();
  }

  void _releaseAdController() {
    final c = _adVideoController;
    if (c != null) AdSoundFocus.release(c);
    c?.dispose();
    _adVideoController = null;
  }

  /// Numéro du dernier chargement vidéo : un chargement plus ancien qui finit en retard ne doit jamais installer sa vidéo
  /// sous la carte d'une autre pub (la vidéo d'une pub s'affichait parfois sur une autre, 25/12/2026).
  int _initSeq = 0;

  Future<void> _initAdVideo(Map<String, dynamic> picked, UserAuthProvider auth) async {
    final seq = ++_initSeq;
    _releaseAdController();
    // Boost entité sans post → pas de vidéo à lire
    if (picked['isEntityBoost'] == true || picked['post'] == null) return;
    try {
      final post = Post.fromJson(picked['post'] as Map<String, dynamic>);
      final isVideo = post.dataType == PostDataType.VIDEO.name ||
          (post.url_media?.contains('.mp4') ?? false) ||
          (post.url_media?.contains('.mov') ?? false);
      if (!isVideo || post.url_media?.isEmpty != false) return;
      final cdnUrl = auth.convertToCdnUrl(post.url_media!, auth.appDefaultData);

      // 1. Contrôleur pré-initialisé disponible → lecture immédiate sans spinner
      final adId = (picked['ad'] as Map<String, dynamic>?)?['id'] as String?;
      if (adId != null) {
        final preloaded = AdPreloadService.instance.claimController(adId);
        if (preloaded != null && preloaded.value.isInitialized) {
          _adVideoController = preloaded;
          preloaded.setVolume(_adVolume);   // avec le son (19/11/2026 : la pub démarrait toujours sans son)
          preloaded.setLooping(true);
          if (_adVisible) preloaded.play();
          _syncAdSound();
          if (mounted) setState(() => _adVideoInitialized = true);
          return;
        }
        preloaded?.dispose();
      }

      // 2. Fallback : cache disque (file) si dispo, sinon réseau + mise en cache bg
      final ctrl = await MediaCacheService.adVideoController(post.url_media!, networkUrl: cdnUrl);
      if (seq != _initSeq || !mounted) { ctrl.dispose(); return; }   // une autre pub a pris la place entre-temps
      _adVideoController = ctrl;
      await ctrl.initialize();
      if (seq != _initSeq || !mounted) return;   // déjà libérée par le chargement suivant
      await ctrl.setVolume(_adVolume);
      ctrl.setLooping(true);
      if (_adVisible) ctrl.play();
      _syncAdSound();
      if (mounted) setState(() => _adVideoInitialized = true);
    } catch (_) {
      if (seq == _initSeq) _releaseAdController();
    }
  }

  Future<void> _recordView(Map<String, dynamic> adData) async {
    if (_viewRecorded) return;
    _viewRecorded = true;
    try {
      final ad = Advertisement.fromJson(adData['ad'] as Map<String, dynamic>);
      if (ad.id == null) return;
      // vue comptée par le moteur d'Afrolook Ads (plus d'écriture directe dans Advertisements)
      AdsEngineService.instance.view(ad.id!, format: 'native', slot: _slot, onRefused: () => _onRefused(ad.id!));
    } catch (e) {
      printVm('AfrolookInlineAd._recordView error: $e');
    }
  }

  Future<void> _recordClick(Advertisement ad) async {
    if (ad.id == null) return;
    AdsEngineService.instance.click(ad.id!, format: 'native', slot: _slot);
  }

  /// Le serveur ne peut pas compter cette annonce pour cette personne (plafond du jour, annonce terminée, hors cible) : on la retire au lieu de la montrer sans la compter.
  void _onRefused(String adId) {
    if (!mounted) return;
    final auth = Provider.of<UserAuthProvider>(context, listen: false);
    auth.dropAdvertisement(adId);
    AfrolookAdsPool.instance.drop(adId);
    if (auth.advertisements.isEmpty) {
      setState(() => _adData = null);
      return;
    }
    _lastAdId = null;
    _pickAd(rotate: true);
  }

  void _showPremiumModal(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF111111);
    final textSecondary = isDark ? const Color(0xFFAAAAAA) : const Color(0xFF666666);

    showResponsiveBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFD700), Color(0xFFFF416C)],
                ),
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(Icons.workspace_premium, color: Colors.white, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              'Passez à Gold',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: textPrimary, decoration: TextDecoration.none),
            ),
            const SizedBox(height: 8),
            Text(
              'Profitez d\'Afrolook sans interruption publicitaire.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: textSecondary, decoration: TextDecoration.none),
            ),
            const SizedBox(height: 20),
            // Avantages
            _premiumBenefit(Icons.block, 'Aucune pub dans le feed', textPrimary, textSecondary),
            _premiumBenefit(Icons.video_library, 'Vidéos sans interruption', textPrimary, textSecondary),
            _premiumBenefit(Icons.star, 'Badge Gold exclusif', textPrimary, textSecondary),
            _premiumBenefit(Icons.support_agent, 'Support prioritaire', textPrimary, textSecondary),
            const SizedBox(height: 24),
            // Prix
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700).withOpacity(0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.4)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${AfrolookAbonnement.prixGoldBase.toInt()} F',   // il n'y a plus que Gratuit et Gold
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: const Color(0xFFFF8C00), decoration: TextDecoration.none),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '/ mois',
                    style: TextStyle(fontSize: 14, color: textSecondary, decoration: TextDecoration.none),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Bouton S'abonner
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => AbonnementScreen(initialTab: 1)));
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFFD700), Color(0xFFFF416C)],
                    ),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'S\'abonner maintenant',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Text(
                'Non merci, continuer avec les pubs',
                style: TextStyle(fontSize: 12, color: textSecondary, decoration: TextDecoration.none),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _premiumBenefit(IconData icon, String text, Color textPrimary, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 32, height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 16, color: const Color(0xFFFF8C00)),
          ),
          const SizedBox(width: 12),
          Text(text, style: TextStyle(fontSize: 13, color: textPrimary, decoration: TextDecoration.none)),
        ],
      ),
    );
  }

  // ── Helpers profil créateur ──────────────────────────────────────

  String _ownerCtaLabel(String? type) {
    switch (type) {
      case 'canal':     return "S'abonner";
      case 'group':     return 'Rejoindre';
      case 'event':     return 'Participer';
      case 'challenge': return 'Participer';
      case 'product':   return 'Commander';
      case 'service':   return 'Contacter';
      case 'content':   return 'Voir';
      case 'user':      return 'Suivre';
      default:          return 'Voir';
    }
  }

  void _navigateToAdOwner(BuildContext context, Advertisement ad) {
    final id = ad.ownerId;
    if (id == null || id.isEmpty) return;
    if (!context.mounted) return;
    try {
      switch (ad.ownerType) {
        case 'canal':
          final canal = Canal(
            id: id,
            titre: ad.ownerName,
            urlImage: ad.ownerAvatar,
            suivi: ad.ownerFollowers ?? 0,
          );
          canal.usersSuiviId ??= [];
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => CanalDetails(canal: canal),
          ));
          break;
        case 'group':
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => GroupChatPage(
              groupId: id,
              groupName: ad.ownerName ?? 'Groupe',
              groupImageUrl: ad.ownerAvatar ?? '',
            ),
          ));
          break;
        case 'user':
        default:
          final user = UserData()
            ..id = id
            ..pseudo = ad.ownerName ?? ''
            ..imageUrl = ad.ownerAvatar ?? '';
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => OtherUserPage(otherUser: user),
          ));
      }
    } catch (e) {
      printVm('_navigateToAdOwner error: $e');
    }
  }

  bool _isAdmin(UserAuthProvider auth) =>
      AbonnementUtils.isAdmin(auth.loginUserData?.role);

  // ── Dispatcher entité ──────────────────────────────────────────────
  Widget _buildEntityBoostBanner(BuildContext context, Advertisement ad, String adDescription) {
    if (ad.ownerName?.isEmpty != false) return const SizedBox.shrink();
    if (widget.compact) return _buildEntityBoostBannerHorizontal(context, ad, adDescription);
    // maquette H : carte centrée, grand avatar, bouton vert
    return EntityBoostCard(ad: ad, followers: _liveFollowers, onOpen: () {
      _navigateToAdOwner(context, ad);
      _recordClick(ad);
    });
  }

  // ── Bannière horizontale compacte (pages détails image + vidéo) ─────
  Widget _buildEntityBoostBannerHorizontal(BuildContext context, Advertisement ad, String adDescription) {
    final colors = AppColors.of(context);
    final auth = Provider.of<UserAuthProvider>(context, listen: false);
    final showClicks = _isAdmin(auth);
    final typeLabel = ad.ownerType == 'canal' ? 'Canal' : ad.ownerType == 'group' ? 'Groupe' : 'Créateur';
    final ctaLabel  = ad.ownerType == 'canal' ? "S'abonner" : ad.ownerType == 'group' ? 'Rejoindre' : 'Suivre';
    final ctaIcon   = ad.ownerType == 'canal' ? Icons.notifications_none : ad.ownerType == 'group' ? Icons.login : Icons.person_add;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _isCtaLoading ? null : () {
            _navigateToAdOwner(context, ad);
            setState(() => _isCtaLoading = true);
            _recordClick(ad).whenComplete(() { if (mounted) setState(() => _isCtaLoading = false); });
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.border),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: const Border.fromBorderSide(BorderSide(color: Color(0xFFFFD700), width: 2)),
                  ),
                  child: ClipOval(
                    child: ad.ownerAvatar?.isNotEmpty == true
                        ? CachedNetworkImage(imageUrl: ad.ownerAvatar!, fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(color: colors.surfaceVariant,
                              child: const Icon(Icons.person, color: Color(0xFFFFD700), size: 20)))
                        : Container(color: colors.surfaceVariant,
                            child: const Icon(Icons.person, color: Color(0xFFFFD700), size: 20)),
                  ),
                ),
                const SizedBox(width: 10),
                // Texte
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Badges
                      Row(
                        children: [
                          _sponsoredBadge(),
                          const SizedBox(width: 4),
                          _typeBadge(typeLabel),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(ad.ownerName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
                          color: colors.textPrimary, decoration: TextDecoration.none)),
                      if (adDescription.isNotEmpty) ...[
                        const SizedBox(height: 1),
                        Text(adDescription, maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: colors.textSecondary, decoration: TextDecoration.none)),
                      ],
                      if ((ad.views ?? 0) > 0)
                        Row(children: [
                          Icon(Icons.remove_red_eye_outlined, size: 10, color: colors.textSecondary),
                          const SizedBox(width: 2),
                          Text('${ad.views}', style: TextStyle(fontSize: 9, color: colors.textSecondary, decoration: TextDecoration.none)),
                          if (showClicks && (ad.clicks ?? 0) > 0) ...[
                            const SizedBox(width: 8),
                            Icon(Icons.touch_app_outlined, size: 10, color: colors.textSecondary),
                            const SizedBox(width: 2),
                            Text('${ad.clicks}', style: TextStyle(fontSize: 9, color: colors.textSecondary, decoration: TextDecoration.none)),
                          ],
                        ]),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // CTA
                GestureDetector(
                  onTap: _isCtaLoading ? null : () {
                    _navigateToAdOwner(context, ad);
                    setState(() => _isCtaLoading = true);
                    _recordClick(ad).whenComplete(() { if (mounted) setState(() => _isCtaLoading = false); });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFD700),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: _isCtaLoading
                        ? const SizedBox(
                            height: 18, width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation(Color(0xFF5a3d00))))
                        : Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(ctaIcon, size: 13, color: const Color(0xFF5a3d00)),
                              const SizedBox(width: 4),
                              Text(ctaLabel,
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800,
                                  color: Color(0xFF5a3d00), decoration: TextDecoration.none)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Carte Profil (user) ─────────────────────────────────────────────
  Widget _buildProfileCard(BuildContext context, Advertisement ad, String adDescription) {
    final colors = AppColors.of(context);
    final posts = ad.ownerRecentPosts ?? [];
    final disableAnim = MediaQuery.of(context).disableAnimations;

    return _buildEntityCardShell(
      context: context,
      ad: ad,
      colors: colors,
      disableAnim: disableAnim,
      ctaLabel: 'Suivre',
      ctaIcon: Icons.person_add,
      visualZone: ad.ownerAvatar?.isNotEmpty == true
          ? ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: SizedBox(
                width: double.infinity,
                height: 110,
                child: Stack(
                  children: [
                    // Image profil en grand (full-width, légèrement floutée en fond)
                    Positioned.fill(
                      child: CachedNetworkImage(
                        imageUrl: ad.ownerAvatar!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [Color(0xFF7A5A9E), Color(0xFF5A3A7E)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Overlay léger pour lisibilité
                    Positioned.fill(
                      child: Container(color: Colors.black.withOpacity(0.25)),
                    ),
                    // Avatar centré net (cercle)
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          width: 80, height: 80,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.fromBorderSide(BorderSide(color: Color(0xFFFFD700), width: 3)),
                          ),
                          child: ClipOval(
                            child: CachedNetworkImage(imageUrl: ad.ownerAvatar!, fit: BoxFit.cover,
                                errorWidget: (_, __, ___) => _profileAvatarFallback()),
                          ),
                        ),
                      ),
                    ),
                    Positioned(top: 8, right: 12,
                      child: const Icon(Icons.info_outline, size: 16, color: Colors.white54)),
                  ],
                ),
              ),
            )
          : Stack(
              children: [
                Container(
                  width: double.infinity,
                  height: 100,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF7A5A9E), Color(0xFF5A3A7E)],
                    ),
                    borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                  ),
                ),
                Positioned.fill(
                  child: Center(child: _profileAvatarFallback()),
                ),
                Positioned(top: 8, right: 12,
                  child: const Icon(Icons.info_outline, size: 16, color: Colors.white54)),
              ],
            ),
      badgesInline: true,
      typeLabel: 'Créateur',
      posts: posts,
      adDescription: adDescription,
    );
  }

  Widget _profileAvatarFallback() => Container(
    color: const Color(0xFF7A5A9E),
    child: const Icon(Icons.person, color: Color(0xFFFFD700), size: 34),
  );

  // ── Carte Canal ─────────────────────────────────────────────────────
  Widget _buildCanalCard(BuildContext context, Advertisement ad, String adDescription) {
    final colors = AppColors.of(context);
    final posts = ad.ownerRecentPosts ?? [];
    final disableAnim = MediaQuery.of(context).disableAnimations;
    final hasCover = ad.ownerCoverImage?.isNotEmpty == true;

    return _buildEntityCardShell(
      context: context,
      ad: ad,
      colors: colors,
      disableAnim: disableAnim,
      ctaLabel: "S'abonner",
      ctaIcon: Icons.notifications_none,
      visualZone: hasCover
          ? _buildCoverWithLogoFromUrl(
              coverUrl: ad.ownerCoverImage!,
              logo: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 52, height: 52,
                  child: ad.ownerAvatar?.isNotEmpty == true
                      ? CachedNetworkImage(imageUrl: ad.ownerAvatar!, fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => _canalLogoFallback())
                      : _canalLogoFallback(),
                ),
              ),
              logoShape: BoxShape.rectangle,
              logoRadius: 11,
              borderColor: colors.surface,
            )
          : _buildCoverWithLogo(
              coverColor: const Color(0xFF1C4A6E),
              logo: ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 52, height: 52,
                  child: ad.ownerAvatar?.isNotEmpty == true
                      ? CachedNetworkImage(imageUrl: ad.ownerAvatar!, fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => _canalLogoFallback())
                      : _canalLogoFallback(),
                ),
              ),
              logoShape: BoxShape.rectangle,
              logoRadius: 11,
              badgeTypeLabel: 'Canal',
              borderColor: colors.surface,
            ),
      badgesInline: false,
      typeLabel: 'Canal',
      posts: posts,
      adDescription: adDescription,
    );
  }

  Widget _canalLogoFallback() => Container(
    color: const Color(0xFF1C4A6E),
    child: const Icon(Icons.podcasts, color: Colors.white70, size: 26),
  );

  // ── Carte Groupe ────────────────────────────────────────────────────
  Widget _buildGroupCard(BuildContext context, Advertisement ad, String adDescription) {
    final colors = AppColors.of(context);
    final posts = ad.ownerRecentPosts ?? [];
    final disableAnim = MediaQuery.of(context).disableAnimations;

    return _buildEntityCardShell(
      context: context,
      ad: ad,
      colors: colors,
      disableAnim: disableAnim,
      ctaLabel: 'Rejoindre',
      ctaIcon: Icons.login,
      visualZone: _buildCoverWithLogo(
        coverColor: const Color(0xFF3D2560),
        logo: ClipOval(
          child: SizedBox(
            width: 52, height: 52,
            child: ad.ownerAvatar?.isNotEmpty == true
                ? CachedNetworkImage(imageUrl: ad.ownerAvatar!, fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => _groupLogoFallback())
                : _groupLogoFallback(),
          ),
        ),
        logoShape: BoxShape.circle,
        logoRadius: 26,
        badgeTypeLabel: 'Groupe',
        borderColor: colors.surface,
      ),
      badgesInline: false,
      typeLabel: 'Groupe',
      posts: posts,
      adDescription: adDescription,
    );
  }

  Widget _groupLogoFallback() => Container(
    color: const Color(0xFF3D2560),
    child: const Icon(Icons.people, color: Colors.white70, size: 26),
  );

  // ── Cover + logo chevauchant (canal / groupe) ───────────────────────
  Widget _buildCoverWithLogo({
    required Color coverColor,
    required Widget logo,
    required BoxShape logoShape,
    required double logoRadius,
    required String badgeTypeLabel,
    required Color borderColor,
  }) {
    return SizedBox(
      height: 78 + 24 + 4, // bandeau + dépassement logo + marge
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Bandeau cover
          Container(
            width: double.infinity,
            height: 78,
            decoration: BoxDecoration(
              color: coverColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Stack(children: [
              // Texture légère
              Opacity(
                opacity: 0.12,
                child: Container(
                  decoration: const BoxDecoration(
                    borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Colors.white24, Colors.transparent],
                    ),
                  ),
                ),
              ),
              // Badge info
              Positioned(top: 8, right: 12,
                child: const Icon(Icons.info_outline, size: 16, color: Colors.white54)),
            ]),
          ),
          // Logo chevauchant
          Positioned(
            bottom: 4,
            left: 0, right: 0,
            child: Center(
              child: Container(
                width: 52 + 6, height: 52 + 6,
                decoration: BoxDecoration(
                  shape: logoShape,
                  borderRadius: logoShape == BoxShape.rectangle ? BorderRadius.circular(logoRadius + 3) : null,
                  color: borderColor,
                ),
                padding: const EdgeInsets.all(3),
                child: logo,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Cover depuis URL réelle (canal avec image de couverture) ──────────
  Widget _buildCoverWithLogoFromUrl({
    required String coverUrl,
    required Widget logo,
    required BoxShape logoShape,
    required double logoRadius,
    required Color borderColor,
  }) {
    return SizedBox(
      height: 78 + 24 + 4,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: SizedBox(
              width: double.infinity,
              height: 78,
              child: CachedNetworkImage(
                imageUrl: coverUrl,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFF1C4A6E),
                  child: const Icon(Icons.podcasts, color: Colors.white24, size: 32),
                ),
              ),
            ),
          ),
          Positioned(top: 8, right: 12,
            child: const Icon(Icons.info_outline, size: 16, color: Colors.white54)),
          Positioned(
            bottom: 4,
            left: 0, right: 0,
            child: Center(
              child: Container(
                width: 52 + 6, height: 52 + 6,
                decoration: BoxDecoration(
                  shape: logoShape,
                  borderRadius: logoShape == BoxShape.rectangle ? BorderRadius.circular(logoRadius + 3) : null,
                  color: borderColor,
                ),
                padding: const EdgeInsets.all(3),
                child: logo,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Shell commun aux 3 cartes ───────────────────────────────────────
  Widget _buildEntityCardShell({
    required BuildContext context,
    required Advertisement ad,
    required AppColors colors,
    required bool disableAnim,
    required String ctaLabel,
    required IconData ctaIcon,
    required Widget visualZone,
    required bool badgesInline,
    required String typeLabel,
    required List<dynamic> posts,
    required String adDescription,
  }) {
    final auth = Provider.of<UserAuthProvider>(context, listen: false);
    final showClicks = _isAdmin(auth);
    Widget sponsoredBadges = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _sponsoredBadge(),
        const SizedBox(width: 5),
        _typeBadge(typeLabel),
      ],
    );

    Widget ctaButton = AnimatedBuilder(
      animation: _bounceCtrl,
      builder: (_, child) {
        final offset = disableAnim ? 0.0 : _bounceOffset.value;
        final scale  = disableAnim ? 1.0 : _bounceScale.value;
        return Transform.translate(
          offset: Offset(0, offset),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: GestureDetector(
        onTap: _isCtaLoading ? null : () {
          _navigateToAdOwner(context, ad);
          setState(() => _isCtaLoading = true);
          _recordClick(ad).whenComplete(() { if (mounted) setState(() => _isCtaLoading = false); });
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFFFFD700),
            borderRadius: BorderRadius.circular(30),
          ),
          child: _isCtaLoading
              ? const Center(
                  child: SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Color(0xFF5a3d00)))))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(ctaIcon, size: 16, color: const Color(0xFF5a3d00)),
                    const SizedBox(width: 6),
                    Text(ctaLabel,
                      style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800,
                        color: Color(0xFF5a3d00), decoration: TextDecoration.none,
                      )),
                  ],
                ),
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => _navigateToAdOwner(context, ad),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.border),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Zone visuelle
                visualZone,

                // Badges inline (profil uniquement — ils sont dans la visual zone pour canal/groupe)
                if (badgesInline)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                    child: sponsoredBadges,
                  )
                else
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: sponsoredBadges,
                  ),

                // Nom + abonnés
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
                  child: Column(
                    children: [
                      Text(
                        ad.ownerName ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w700,
                          color: colors.textPrimary, decoration: TextDecoration.none,
                        ),
                      ),
                      // Description publicitaire
                      if (adDescription.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          adDescription,
                          maxLines: 2, overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5, color: colors.textPrimary,
                            height: 1.4, decoration: TextDecoration.none,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Mini-posts grid
                if (posts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        ...posts.take(3).map((p) {
                          final thumb = p['thumb'] as String? ?? '';
                          final isVid = p['isVideo'] as bool? ?? false;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 3),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(5),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: Stack(fit: StackFit.expand, children: [
                                    thumb.isNotEmpty
                                        ? CachedNetworkImage(imageUrl: thumb, fit: BoxFit.cover,
                                            placeholder: (_, __) => Container(color: colors.surfaceVariant),
                                            errorWidget: (_, __, ___) => Container(color: colors.surfaceVariant))
                                        : Container(color: colors.surfaceVariant),
                                    Container(color: Colors.black.withOpacity(0.32)),
                                    if (isVid) const Center(child: Icon(Icons.play_circle_outline, color: Colors.white70, size: 18)),
                                  ]),
                                ),
                              ),
                            ),
                          );
                        }),
                        // Remplir si < 3 posts
                        ...List.generate((3 - posts.length).clamp(0, 3),
                          (_) => const Expanded(child: SizedBox.shrink())),
                      ],
                    ),
                  ),
                ],

                // Stats + CTA sur la même ligne
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Stats (vues + clics admin)
                      if ((ad.views ?? 0) > 0) ...[
                        Icon(Icons.remove_red_eye_outlined, size: 11, color: colors.textSecondary),
                        const SizedBox(width: 3),
                        Text('${ad.views ?? 0}',
                            style: TextStyle(fontSize: 10, color: colors.textSecondary,
                                decoration: TextDecoration.none)),
                      ],
                      if (showClicks && (ad.clicks ?? 0) > 0) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.touch_app_outlined, size: 11, color: colors.textSecondary),
                        const SizedBox(width: 3),
                        Text('${ad.clicks ?? 0}',
                            style: TextStyle(fontSize: 10, color: colors.textSecondary,
                                decoration: TextDecoration.none)),
                      ],
                      const Spacer(),
                      // "Ne plus voir"
                      GestureDetector(
                        onTap: () => _showPremiumModal(context),
                        child: const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.workspace_premium, size: 10, color: Colors.grey),
                              SizedBox(width: 3),
                              Text('Ne plus voir',
                                style: TextStyle(fontSize: 10, color: Colors.grey,
                                  decoration: TextDecoration.none, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        ),
                      ),
                      // CTA compact à droite (bounce gardé)
                      AnimatedBuilder(
                        animation: _bounceCtrl,
                        builder: (_, child) {
                          final offset = MediaQuery.of(context).disableAnimations ? 0.0 : _bounceOffset.value;
                          final scale  = MediaQuery.of(context).disableAnimations ? 1.0 : _bounceScale.value;
                          return Transform.translate(
                            offset: Offset(0, offset),
                            child: Transform.scale(scale: scale, child: child),
                          );
                        },
                        child: GestureDetector(
                          onTap: _isCtaLoading ? null : () {
                            _navigateToAdOwner(context, ad);
                            setState(() => _isCtaLoading = true);
                            _recordClick(ad).whenComplete(() { if (mounted) setState(() => _isCtaLoading = false); });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFD700),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: _isCtaLoading
                                ? const SizedBox(
                                    height: 16, width: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation(Color(0xFF5a3d00))))
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(ctaIcon, size: 14, color: const Color(0xFF5a3d00)),
                                      const SizedBox(width: 5),
                                      Text(ctaLabel,
                                        style: const TextStyle(
                                          fontSize: 12, fontWeight: FontWeight.w800,
                                          color: Color(0xFF5a3d00), decoration: TextDecoration.none,
                                        )),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _sponsoredBadge() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFF8C00)]),
      borderRadius: BorderRadius.circular(4),
    ),
    child: const Text('Sponsorisé',
      style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: Colors.white, decoration: TextDecoration.none)),
  );

  Widget _typeBadge(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: const Color(0xFFFFD700).withOpacity(0.15),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(label,
      style: const TextStyle(fontSize: 9, color: Color(0xFFFFD700), fontWeight: FontWeight.w700, decoration: TextDecoration.none)),
  );


  Widget _buildOwnerSection(BuildContext context, Advertisement ad, Color subText) {
    if (ad.ownerName?.isEmpty != false) return const SizedBox.shrink();
    final label = _ownerCtaLabel(ad.ownerType);
    final posts = ad.ownerRecentPosts ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Ligne profil ──
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              ClipOval(
                child: SizedBox(
                  width: 24, height: 24,
                  child: ad.ownerAvatar?.isNotEmpty == true
                      ? CachedNetworkImage(
                          imageUrl: ad.ownerAvatar!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(color: const Color(0xFFFFD700).withOpacity(0.3)),
                          errorWidget: (_, __, ___) => Container(color: const Color(0xFFFFD700).withOpacity(0.3)),
                        )
                      : Container(
                          color: const Color(0xFFFFD700).withOpacity(0.3),
                          child: const Icon(Icons.person, size: 14, color: Color(0xFFFFD700)),
                        ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ad.ownerName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 10.5, color: subText, fontWeight: FontWeight.w600),
                    ),
                    if (ad.ownerDescription?.isNotEmpty == true)
                      Text(
                        ad.ownerDescription!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9, color: subText.withOpacity(0.6)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: _isCtaLoading ? null : () {
                  _navigateToAdOwner(context, ad);
                  setState(() => _isCtaLoading = true);
                  _recordClick(ad).whenComplete(() { if (mounted) setState(() => _isCtaLoading = false); });
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.5)),
                  ),
                  child: _isCtaLoading
                      ? const SizedBox(
                          height: 14, width: 14,
                          child: CircularProgressIndicator(strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Color(0xFFFFD700))))
                      : Text(
                          label,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFFD700),
                            decoration: TextDecoration.none,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        // ── Mini-feed 3 derniers posts ──
        if (posts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                ...posts.take(3).map((p) {
                  final thumb = p['thumb'] as String? ?? '';
                  final isVideo = p['isVideo'] as bool? ?? false;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (thumb.isNotEmpty)
                                CachedNetworkImage(
                                  imageUrl: thumb,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(color: Colors.grey.shade800),
                                  errorWidget: (_, __, ___) => Container(color: Colors.grey.shade800),
                                )
                              else
                                Container(color: Colors.grey.shade800),
                              // Overlay sombre
                              Container(color: Colors.black.withOpacity(0.35)),
                              // Icône vidéo si nécessaire
                              if (isVideo)
                                const Center(
                                  child: Icon(Icons.play_circle_outline, color: Colors.white70, size: 18),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                // Remplir si moins de 3 posts
                ...List.generate(
                  (3 - posts.length).clamp(0, 3),
                  (_) => const Expanded(child: SizedBox.shrink()),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Alias pour compatibilité avec les anciens appels
  Widget _buildOwnerRow(BuildContext context, Advertisement ad, Color subText) =>
      _buildOwnerSection(context, ad, subText);

  void _openPostPage(BuildContext context, Post post, Advertisement ad) {
    _recordClick(ad);
    // annonce d'Afrolook Ads : la « publication » est faite avec son visuel (identifiant ad_…), il n'y a rien à ouvrir à part le lien de l'annonceur
    if ((post.id ?? '').startsWith('ad_')) {
      if ((ad.actionUrl ?? '').isNotEmpty) AdActions.open(ad);
      return;
    }
    if (post.dataType == PostDataType.VIDEO.name ||
        (post.url_media?.contains('.mp4') ?? false) ||
        (post.url_media?.contains('.mov') ?? false)) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PostDetailsVideoFormatTel(initialPost: post, isIn: false),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => DetailsPost(post: post)),
      );
    }
  }

  String? _thumbUrl(Post post) {
    if (post.thumbnail?.isNotEmpty == true) return post.thumbnail;
    final firstImg = post.images?.isNotEmpty == true ? post.images!.first : null;
    if (firstImg?.isNotEmpty == true) return firstImg;
    if (post.dataType != 'VIDEO' && post.url_media?.isNotEmpty == true) return post.url_media;
    // Post texte avec aperçu de lien : l'image de l'aperçu sert de miniature à la pub.
    final lp = post.linkPreview;
    final lpImg = lp == null ? null : (lp['image'] ?? '').toString();
    if (lpImg != null && lpImg.isNotEmpty) return lpImg;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(key: ValueKey('afrolook_inline_ad_${identityHashCode(this)}'), onVisibilityChanged: _onAdVisibility, child: _buildAd(context));
  }

  Widget _buildAd(BuildContext context) {
    final auth = Provider.of<UserAuthProvider>(context);
    final abonnement = auth.loginUserData.abonnement;
    final role = auth.loginUserData.role;

    // Gold : plus de pub ; Premium et gratuit en voient ; un admin en voit toujours (voir AdGate).
    if (!AdGate.userSeesAds(auth.loginUserData)) return const SizedBox.shrink();

    // Retry si advertisements vient d'arriver après initState
    if (_adData == null && auth.advertisements.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _adData == null) _pickAd();
      });
    }

    if (_adData == null) return const SizedBox.shrink();

    final isEntityBoost = _adData!['isEntityBoost'] == true;
    final ad = Advertisement.fromJson(_adData!['ad'] as Map<String, dynamic>);

    // ── Boost entité (profil / canal / groupe) ──
    if (isEntityBoost) {
      final adDescription = ad.description ?? '';
      return _buildEntityBoostBanner(context, ad, adDescription);
    }

    // ── Pub post standard ──
    final post = Post.fromJson(_adData!['post'] as Map<String, dynamic>);

    // ── Annonce d'un annonceur du site : la MARQUE, jamais un profil (maquette A, B, G, E, F) ──
    if (isBrandPost(post)) {
      final ctrl = _adVideoInitialized ? _adVideoController : null;
      Future<void> act() async {
        await _recordClick(ad);
        await AdActions.open(ad);
      }
      Future<void> details() async {
        _recordClick(ad);
        // une seule pub à la fois : celle-ci se met en pause pendant le détail, puis reprend au retour
        final c = _adVideoController;
        c?.pause();
        if (c != null) AdSoundFocus.release(c);
        await Navigator.push(context, MaterialPageRoute(builder: (_) => AdDetailPage(ad: ad, post: post)));
        if (!mounted) return;
        if (_adVisible && c != null && identical(c, _adVideoController) && c.value.isInitialized) c.play();
        _syncAdSound();
      }
      if (widget.banner) return BrandBanner(ad: ad, post: post, onOpenDetails: details, onAction: act, videoController: ctrl);
      if (widget.compact) return BrandAdCompact(ad: ad, post: post, onOpenDetails: details, onAction: act, videoController: ctrl);
      return BrandAdCard(ad: ad, post: post, onOpenDetails: details, onAction: act, videoController: ctrl);
    }

    // ── Boost d'une publication d'un membre (le profil existe) : maquette D ──
    if (!widget.compact && !widget.banner && ad.ownerType == 'user' && (ad.ownerName ?? '').isNotEmpty) {
      return MemberBoostCard(
        ad: ad,
        post: post,
        videoController: _adVideoInitialized ? _adVideoController : null,
        onOpenPost: () => _openPostPage(context, post, ad),
        onFollow: () {
          _navigateToAdOwner(context, ad);
          _recordClick(ad);
        },
      );
    }
    final thumb = _thumbUrl(post);
    final caption = post.description ?? '';
    final btnText = ad.actionButtonText ?? 'En savoir plus';

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF1A1A1A) : const Color(0xFFF5F5F5);
    final textColor = isDark ? Colors.white : const Color(0xFF111111);
    final subText = isDark ? const Color(0xFFAAAAAA) : const Color(0xFF666666);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () => _openPostPage(context, post, ad),
          child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: isDark ? Colors.white12 : Colors.black12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header sponsorisé
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Sponsorisé',
                        style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            decoration: TextDecoration.none),
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.info_outline, size: 14, color: subText),
                  ],
                ),
              ),
              // Contenu
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Thumbnail ou vidéo muette
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 72, height: 72,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(color: isDark ? Colors.white10 : Colors.black12),
                            if (_adVideoInitialized && _adVideoController != null)
                              FittedBox(
                                fit: BoxFit.cover,
                                child: SizedBox(
                                  width: _adVideoController!.value.size.width,
                                  height: _adVideoController!.value.size.height,
                                  child: VideoPlayer(_adVideoController!),
                                ),
                              )
                            else if (thumb != null)
                              CachedNetworkImage(
                                imageUrl: thumb,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => const SizedBox(),
                                errorWidget: (_, __, ___) => Icon(Icons.image, color: subText),
                              )
                            else
                              Icon(post.linkPreview != null ? Icons.link_rounded : Icons.image, color: subText),
                            // Vidéo prête : bouton de son ; sinon badge « lecture » (il restait posé sur la vidéo en lecture, 29/11/2026)
                            if (_adVideoInitialized && _adVideoController != null)
                              Positioned(right: 0, bottom: 0, child: AdMiniSoundButton(_adVideoController!))
                            else if (post.dataType == PostDataType.VIDEO.name ||
                                (post.url_media?.contains('.mp4') ?? false))
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.55),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.play_arrow, color: Colors.white, size: 18),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (thumb != null) const SizedBox(width: 10),
                    // Texte
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (caption.isNotEmpty)
                            Text(
                              caption,
                              maxLines: ad.ownerName?.isNotEmpty == true ? 1 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: textColor,
                                height: 1.3,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          // Profil / entité boostée
                          _buildOwnerRow(context, ad, subText),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (ad.actionUrl?.isNotEmpty == true || ad.actionButtonText?.isNotEmpty == true) ...[
                              GestureDetector(
                                onTap: () async {
                                  await _recordClick(ad);
                                  await AdActions.open(ad);
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFFFFD700), Color(0xFFFF8C00)],
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    btnText,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                        decoration: TextDecoration.none),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ],
                              GestureDetector(
                                onTap: () => _showPremiumModal(context),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.workspace_premium, size: 10, color: Colors.grey),
                                    SizedBox(width: 3),
                                    Text('Ne plus voir',
                                      style: TextStyle(fontSize: 10, color: Colors.grey,
                                        decoration: TextDecoration.none, fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
        ), // GestureDetector card
      ],
    );
  }
}
