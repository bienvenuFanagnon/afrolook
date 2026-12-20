import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../l10n/tr.dart';
import '../../services/api/cinema_api.dart';
import '../../theme/app_colors.dart';

/// Choix de l'extrait vidéo joint à la publication (20/12/2026) : on fait glisser la fenêtre de 15 s,
/// la partie choisie se lit en boucle, puis on partage. Retourne le début choisi (en secondes), ou null si on revient.
class CinemaExcerptPage extends StatefulWidget {
  const CinemaExcerptPage({super.key, required this.episodeId, required this.maxStart, this.seconds = 15});

  final String episodeId;
  final int maxStart;   // 0 : épisode payant, seules les 15 premières secondes (offertes) sont permises
  final int seconds;

  @override
  State<CinemaExcerptPage> createState() => _CinemaExcerptPageState();
}

class _CinemaExcerptPageState extends State<CinemaExcerptPage> {
  VideoPlayerController? _video;
  String? _error;
  int _start = 0;
  bool _seeking = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final play = await CinemaApi.play(widget.episodeId);
      final c = VideoPlayerController.networkUrl(Uri.parse('${play['master_url']}'), formatHint: VideoFormat.hls);
      await c.initialize();
      if (!mounted) {
        await c.dispose();
        return;
      }
      _video = c;
      c.addListener(_loop);
      await c.seekTo(Duration(seconds: _start));
      await c.play();
      if (mounted) setState(() {});
    } catch (e) {
      if (mounted) setState(() => _error = CinemaApi.message(e));
    }
  }

  /// La partie choisie se rejoue en boucle.
  void _loop() {
    final c = _video;
    if (c == null || _seeking) return;
    final end = Duration(seconds: _start + widget.seconds);
    if (c.value.position >= end || (c.value.isCompleted && c.value.position > Duration.zero)) _replay();
  }

  Future<void> _replay() async {
    final c = _video;
    if (c == null || _seeking) return;
    _seeking = true;
    try {
      await c.seekTo(Duration(seconds: _start));
      await c.play();
    } finally {
      _seeking = false;
    }
  }

  @override
  void dispose() {
    _video?.removeListener(_loop);
    _video?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final v = _video;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: Text(context.tr('Choisir l\'extrait'))),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Container(
              color: Colors.black,
              alignment: Alignment.center,
              child: _error != null
                  ? Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(context.tr('L\'aperçu ne peut pas être lu ici. Vous pouvez tout de même partager le début.'), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
                    )
                  : v == null
                      ? const CircularProgressIndicator(color: Colors.white)
                      : GestureDetector(
                          onTap: () {
                            v.value.isPlaying ? v.pause() : v.play();
                            setState(() {});
                          },
                          child: Stack(alignment: Alignment.center, children: [
                            AspectRatio(aspectRatio: v.value.aspectRatio, child: VideoPlayer(v)),
                            if (!v.value.isPlaying) const Icon(Icons.play_arrow_rounded, color: Colors.white70, size: 64),
                          ]),
                        ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: ExcerptPicker(
              start: _start,
              maxStart: widget.maxStart,
              seconds: widget.seconds,
              onChanged: (s) => setState(() => _start = s),
              onChosen: _replay,
              onShare: () {
                _video?.pause();
                Navigator.pop(context, _start);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

String excerptTime(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

/// Ligne de temps avec la fenêtre de l'extrait, réglage à la seconde près, et le bouton de partage.
class ExcerptPicker extends StatelessWidget {
  const ExcerptPicker({super.key, required this.start, required this.maxStart, required this.onChanged, required this.onChosen, required this.onShare, this.seconds = 15});

  final int start;
  final int maxStart;
  final int seconds;
  final ValueChanged<int> onChanged;   // la fenêtre bouge
  final VoidCallback onChosen;         // le choix est posé : on relit la partie
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    Widget step(int by) => TextButton(
          onPressed: (by < 0 ? start > 0 : start < maxStart)
              ? () {
                  onChanged((start + by).clamp(0, maxStart));
                  onChosen();
                }
              : null,
          child: Text(by < 0 ? '−${-by} s' : '+$by s'),
        );
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('${excerptTime(start)} – ${excerptTime(start + seconds)}', textAlign: TextAlign.center, style: TextStyle(color: c.textPrimary, fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      if (maxStart > 0) ...[
        LayoutBuilder(builder: (context, box) {
          final total = maxStart + seconds;
          final width = (box.maxWidth * seconds / total).clamp(28.0, box.maxWidth);
          final free = box.maxWidth - width;
          // le doigt désigne le milieu de la fenêtre
          void move(double dx) => onChanged(free <= 0 ? 0 : (((dx - width / 2) / free).clamp(0.0, 1.0) * maxStart).round());
          return GestureDetector(
            key: const Key('excerpt-timeline'),
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => move(d.localPosition.dx),
            onTapUp: (_) => onChosen(),
            onHorizontalDragUpdate: (d) => move(d.localPosition.dx),
            onHorizontalDragEnd: (_) => onChosen(),
            child: SizedBox(
              height: 44,
              child: Stack(children: [
                Positioned(left: 0, right: 0, top: 18, height: 8, child: DecoratedBox(decoration: BoxDecoration(color: c.divider, borderRadius: BorderRadius.circular(4)))),
                Positioned(
                  left: free * (start / maxStart),
                  width: width,
                  top: 6,
                  bottom: 6,
                  child: DecoratedBox(decoration: BoxDecoration(color: c.primary.withValues(alpha: .35), border: Border.all(color: c.primary, width: 2), borderRadius: BorderRadius.circular(8))),
                ),
              ]),
            ),
          );
        }),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [step(-5), step(-1), step(1), step(5)]),
      ] else
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(context.tr('Épisode payant : l\'extrait est composé des 15 premières secondes offertes.'), textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary)),
        ),
      const SizedBox(height: 4),
      FilledButton.icon(onPressed: onShare, icon: const Icon(Icons.library_add_rounded), label: Text(context.tr('Partager cet extrait'))),
    ]);
  }
}
