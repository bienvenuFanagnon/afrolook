import '../../widgets/busy_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../l10n/tr.dart';
import '../../services/api/cinema_api.dart';
import '../../services/api/users_api.dart';
import '../../theme/app_colors.dart';
import 'cinema_excerpt_page.dart';
import 'cinema_player_page.dart';
import 'cinema_title_page.dart';
import 'cinema_widgets.dart';

/// Profils qui publient dans Cartoon Cinéma (19/12/2026) : abonnement, badge de certification, leurs séries et films, et le partage d'un contenu.

/// Bandeau du profil qui publie : nom, badge, abonnés et bouton d'abonnement.
class CinemaPosterBar extends StatefulWidget {
  const CinemaPosterBar({super.key, required this.poster, this.openChannel = true});

  final Map<String, dynamic> poster;
  final bool openChannel;

  @override
  State<CinemaPosterBar> createState() => _CinemaPosterBarState();
}

class _CinemaPosterBarState extends State<CinemaPosterBar> {
  late bool _following = widget.poster['following'] == true;
  late int _followers = (widget.poster['followers_count'] as num?)?.toInt() ?? 0;
  bool _busy = false;

  String get _id => '${widget.poster['user_id']}';

  @override
  void didUpdateWidget(CinemaPosterBar old) {
    super.didUpdateWidget(old);
    if (old.poster['user_id'] != widget.poster['user_id']) {
      _following = widget.poster['following'] == true;
      _followers = (widget.poster['followers_count'] as num?)?.toInt() ?? 0;
    }
  }

  Future<void> _toggle() async {
    setState(() => _busy = true);
    try {
      if (_following) {
        await UsersApi.unfollow(_id);
        _followers = _followers > 0 ? _followers - 1 : 0;
      } else {
        await UsersApi.follow(_id);
        _followers++;
      }
      _following = !_following;
      if (mounted && _following) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('Abonné : vous serez prévenu à chaque nouvelle publication.'))));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(CinemaApi.message(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final p = widget.poster;
    final avatar = '${p['avatar_url'] ?? ''}';
    return InkWell(
      onTap: widget.openChannel ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => CinemaChannelPage(userId: _id))) : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          CircleAvatar(radius: 19, backgroundColor: c.surfaceVariant, backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar.isEmpty ? Icon(Icons.person_rounded, color: c.textSecondary) : null),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text('${p['name'] ?? ''}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textPrimary, fontSize: 14, fontWeight: FontWeight.w900))),
              if (p['certified'] == true) const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.verified_rounded, size: 16, color: Color(0xFF2D9CDB))),
            ]),
            Text(context.tr('{n} abonnés', {'n': cinemaCount(_followers)}), style: TextStyle(color: c.textSecondary, fontSize: 12)),
          ])),
          if (p['mine'] != true)
            _following
                ? OutlinedButton(onPressed: _busy ? null : _toggle, child: Text(context.tr('Abonné')))
                : FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFD400), foregroundColor: const Color(0xFF121212)),
                    onPressed: _busy ? null : _toggle,
                    child: Text(context.tr('S\'abonner'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
        ]),
      ),
    );
  }
}

/// Partager un épisode (`episode`) ou une série (`serie`) : publication sur Afrolook, ou lien envoyé ailleurs.
/// [onExcerpt] : appelé avant le choix de l'extrait (le lecteur s'en sert pour se mettre en pause).
Future<void> showCinemaShare(BuildContext context, {required String type, required String id, required String url, required String title, VoidCallback? onExcerpt}) {
  final c = AppColors.of(context);
  final messenger = ScaffoldMessenger.of(context);
  void toast(String m) => messenger.showSnackBar(SnackBar(content: Text(m)));
  final posted = context.tr('Publié sur votre profil : vos abonnés peuvent l\'ouvrir.');
  final already = context.tr('Vous l\'avez déjà publié.');
  final copied = context.tr('Lien copié.');
  final text = context.tr('À voir sur Cartoon Cinéma : {t}', {'t': title});
  final publishing = context.tr('Publication sur Afrolook en cours…');
  final preparing = context.tr('Préparation du partage…');
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    builder: (ctx) {
      Widget line(IconData icon, String label, Future<void> Function() run) => ListTile(
            leading: Icon(icon, color: c.textPrimary),
            title: Text(label, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await run();
              } catch (e) {
                toast(CinemaApi.message(e));
              }
            },
          );
      return SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          line(Icons.library_add_rounded, ctx.tr('Publier sur Afrolook'), () async {
            final options = await withBusyDialog(context, preparing, (_) => CinemaApi.shareOptions(type, id));
            if (options['already'] == true) return toast(already);
            int? start;
            final episode = options['episode_id'] as String?;
            if (episode != null) {
              if (!context.mounted) return;
              onExcerpt?.call();
              start = await Navigator.of(context).push<int>(MaterialPageRoute(
                builder: (_) => CinemaExcerptPage(
                  episodeId: episode,
                  maxStart: (options['max_start'] as num?)?.toInt() ?? 0,
                  seconds: (options['seconds'] as num?)?.toInt() ?? 15,
                ),
              ));
              if (start == null) return;   // retour sans partager
            }
            if (!context.mounted) return;
            final created = await withBusyDialog(context, publishing, (_) => CinemaApi.sharePost(type, id, start: start));
            toast(created ? posted : already);
          }),
          line(Icons.share_rounded, ctx.tr('Partager le lien'), () => Share.share('$text\n$url')),
          line(Icons.link_rounded, ctx.tr('Copier le lien'), () async {
            await Clipboard.setData(ClipboardData(text: url));
            toast(copied);
          }),
        ]),
      );
    },
  );
}

/// Page du Cinéma visée par un lien partagé (`…/share/episode/…` ou `…/share/serie/…`), sinon null.
Widget? cinemaPageForLink(String? url) {
  final m = RegExp(r'/share/(episode|serie)/([A-Za-z0-9]+)').firstMatch(url ?? '');
  if (m == null) return null;
  return m.group(1) == 'serie' ? CinemaTitlePage(titleId: m.group(2)!) : CinemaPlayerPage(episodeId: m.group(2)!);
}

/// Notification qui parle d'un partage du Cinéma : on va droit à la vidéo (sauf avis de contrôle `POST_…`, qui montre la publication).
Widget? cinemaPageForNotification(String? url, [String? type]) => (type ?? '').startsWith('POST_') ? null : cinemaPageForLink(url);

/// Question posée à la mise en ligne d'une vidéo : faut-il aussi créer une publication ?
Future<bool> askCinemaPost(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.tr('Créer aussi une publication ?')),
      content: Text(ctx.tr('Elle apparaîtra sur le profil quand la vidéo sera en ligne. Les abonnés cliquent dessus et arrivent directement sur l\'épisode.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.tr('Non'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.tr('Oui, publier'))),
      ],
    ),
  );
  return ok == true;
}

class CinemaChannelPage extends StatefulWidget {
  const CinemaChannelPage({super.key, required this.userId});

  final String userId;

  @override
  State<CinemaChannelPage> createState() => _CinemaChannelPageState();
}

class _CinemaChannelPageState extends State<CinemaChannelPage> {
  Map<String, dynamic>? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await CinemaApi.channel(widget.userId);
      if (mounted) setState(() {
        _data = d;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final poster = _data?['poster'] is Map ? Map<String, dynamic>.from(_data!['poster'] as Map) : null;
    final titles = ((_data?['titles'] as List?) ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background, iconTheme: IconThemeData(color: c.textPrimary), title: Text('${poster?['name'] ?? ''}', style: TextStyle(color: c.textPrimary, fontSize: 17, fontWeight: FontWeight.w800))),
      body: _data == null
          ? Center(child: _error == null ? const CircularProgressIndicator() : Text(_error!, style: TextStyle(color: c.textPrimary)))
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(14), children: [
                if (poster != null) CinemaPosterBar(poster: poster, openChannel: false),
                if ((_data!['about'] as String?)?.isNotEmpty == true) Padding(padding: const EdgeInsets.only(top: 8), child: Text('${_data!['about']}', style: TextStyle(color: c.textSecondary, fontSize: 13))),
                const SizedBox(height: 14),
                if (titles.isEmpty) Text(context.tr('Aucune publication pour le moment.'), style: TextStyle(color: c.textSecondary)),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: .55,
                  children: [
                    for (final t in titles)
                      GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CinemaTitlePage(titleId: '${t['id']}'))),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          Expanded(child: CinemaImage(t['poster_url'] as String?, radius: 10)),
                          const SizedBox(height: 4),
                          Text('${t['title']}', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.textPrimary, fontSize: 12, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ],
                ),
              ]),
            ),
    );
  }
}
