import 'package:flutter/material.dart';
import '../l10n/tr.dart';
import '../models/model_data.dart';
import '../pages/cinema/cinema_channel_page.dart';
import '../theme/app_colors.dart';

/// Publication qui partage un épisode ou une série du Cinéma : libellé « Extrait » (quand la vidéo est jointe)
/// et bouton « Voir l'épisode » (20/12/2026). Rien ne s'affiche pour les autres publications.
class CinemaPostCta extends StatelessWidget {
  const CinemaPostCta({super.key, required this.post, this.dark = false});
  final Post post;
  final bool dark;   // sur une vidéo plein écran

  static final _link = RegExp(r'/share/(episode|serie)/[A-Za-z0-9]+');

  static bool available(Post post) => post.isAdvertisement != true && _link.hasMatch(post.urlLink ?? '');

  @override
  Widget build(BuildContext context) {
    if (!available(post)) return const SizedBox.shrink();
    final c = AppColors.of(context);
    final serie = _link.firstMatch(post.urlLink!)!.group(1) == 'serie';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (post.dataType == PostDataType.VIDEO.name)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Icon(Icons.movie_rounded, size: 16, color: dark ? Colors.white : c.textSecondary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(context.tr('Cartoon Cinéma · Extrait'),
                    style: TextStyle(color: dark ? Colors.white : c.textSecondary, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        FilledButton.icon(
          onPressed: () {
            final page = cinemaPageForLink(post.urlLink);
            if (page != null) Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
          },
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(context.tr(serie ? 'Voir la série' : 'Voir l\'épisode')),
        ),
      ]),
    );
  }
}
