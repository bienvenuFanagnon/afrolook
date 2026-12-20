// « Essayer ce template » sous un post fait avec un template du Studio ou une carte Afrolook (comme sur TikTok) :
// la personne ouvre le même template, déjà rempli, et publie son propre post.

import '../cinema_post_cta.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../../l10n/tr.dart';
import '../../models/model_data.dart';
import '../../pages/cards/card_entry.dart';
import 'community_template_open.dart';
import '../../services/template_link.dart';
import '../../pages/studio/artist_marketplace.dart' show PostSoundCredit;
import '../../theme/app_colors.dart';

class TemplateTry {
  TemplateTry._();

  /// Ouvre le template et, à la fin, le formulaire de post. [fromPostId] : le post d'où l'on vient (il compte l'essai).
  static Future<void> open(BuildContext context, TemplateRef ref, {String? fromPostId}) async {
    if (ref.isCommunity) return CommunityTemplateOpen.byId(context, ref.id, fromPostId: fromPostId);   // modèle d'une personne : chargé du serveur (il peut avoir été retiré)
    if (ref.isMontage) {
      final tp = ref.montage;
      if (tp == null) return;
      // même parcours de création que partout (filtres de visage d'abord s'il y en a, éditeur, formulaire unique) : le post retient le modèle et compte l'essai du post d'origine
      return CommunityTemplateOpen.openMontage(context, tp, fromPostId: fromPostId);
    }
    PostTemplateLink.begin(fromPostId);
    try {
      await CardEntry.openCompose(context, style: ref.cardStyle, template: ref.cardTemplate);
    } finally {
      PostTemplateLink.clear();
    }
  }

  /// Le bouton existe-t-il sur cet appareil ? Le Studio et les cartes ne sont pas disponibles sur le web.
  static bool available(Post post) => !kIsWeb && TemplateRef.parse(post.studioTemplate) != null && post.isAdvertisement != true;
}

/// Appels à l'action d'un post, dans toutes ses pages de détails : le son d'un artiste (« ♪ titre », « Utiliser · 🪙 5 »)
/// et le template ou la carte qui l'a servi (« Essayer ce template »). Rien ne s'affiche si le post n'en a pas.
/// [dark] : sur une vidéo plein écran.
class PostCtaRow extends StatelessWidget {
  const PostCtaRow({super.key, required this.post, this.dark = false});
  final Post post;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (post.isAdvertisement == true) return const SizedBox.shrink();
    final hasSound = post.artistSoundId != null && post.artistSoundId!.isNotEmpty;
    final hasTemplate = TemplateTry.available(post);
    final hasCinema = CinemaPostCta.available(post);
    if (!hasSound && !hasTemplate && !hasCinema) return const SizedBox.shrink();
    final col = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      if (hasCinema) CinemaPostCta(post: post, dark: dark),
      if (hasSound) PostSoundCredit(soundId: post.artistSoundId!, title: post.artistSoundTitle ?? '', dark: dark),
      if (hasTemplate) PostTemplateTry(post: post, dark: dark),
    ]);
    // sur la vidéo plein écran, le bloc est posé sans largeur imposée : on la borne
    return dark ? ConstrainedBox(constraints: const BoxConstraints(maxWidth: 300), child: col) : col;
  }
}

class PostTemplateTry extends StatelessWidget {
  const PostTemplateTry({super.key, required this.post, this.dark = false});
  final Post post;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    if (!TemplateTry.available(post)) return const SizedBox.shrink();
    final ref = TemplateRef.parse(post.studioTemplate)!;
    return TemplateTryPill(ref: ref, tries: post.templateTries, dark: dark, onTap: () => TemplateTry.open(context, ref, fromPostId: post.id));
  }
}

/// La pastille elle-même (utilisée aussi dans les aperçus et les tests).
class TemplateTryPill extends StatelessWidget {
  const TemplateTryPill({super.key, required this.ref, required this.onTap, this.tries = 0, this.dark = false});
  final bool dark;
  final TemplateRef ref;
  final int tries;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                color: dark ? const Color(0x73000000) : null,
                gradient: dark ? null : LinearGradient(colors: [c.primary.withValues(alpha: .16), c.accent.withValues(alpha: .18)]),
                border: Border.all(color: c.primary.withValues(alpha: .5)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(gradient: LinearGradient(colors: [c.primary, c.accent]), shape: BoxShape.circle),
                  child: Icon(Icons.auto_awesome_rounded, size: 13, color: c.onAccent),
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: context.tr(ref.isCard || ref.isCommunity ? 'Essayer ce modèle' : 'Essayer ce template'), style: TextStyle(color: dark ? Colors.white : c.textPrimary, fontWeight: FontWeight.w900, fontSize: 12.5)),
                      if (ref.label.isNotEmpty) TextSpan(text: '  ·  ${ref.label}', style: TextStyle(color: dark ? Colors.white70 : c.textSecondary, fontWeight: FontWeight.w700, fontSize: 12)),
                      if (tries > 0) TextSpan(text: '  ·  ${context.tr(tries > 1 ? '{n} essais' : '{n} essai', {'n': tries > 999 ? '${(tries / 1000).toStringAsFixed(1).replaceAll('.', ',')} k' : tries})}', style: TextStyle(color: c.textSecondary, fontSize: 11.5)),
                    ]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: c.primary),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
