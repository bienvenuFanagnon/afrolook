import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Avancement montré dans la fenêtre d'attente : [progress] de 0 à 1, ou null quand on ne peut pas le mesurer ;
/// [detail] : une ligne en dessous (vitesse, temps restant…).
typedef BusyUpdate = void Function(String message, [double? progress, String? detail]);

/// Montre qu'un traitement est en cours jusqu'à sa réponse (consigne du 20/12/2026). La fenêtre ne se ferme pas d'un toucher à côté ni avec « retour » ;
/// elle disparaît quand [task] se termine, réussie ou non (l'erreur remonte à l'appelant). [hideLabel] ajoute un bouton pour la masquer pendant un long envoi ;
/// [cancelLabel] + [onCancel] ajoutent un bouton pour l'abandonner (l'appelant arrête alors son traitement, qui se termine par une erreur ou un retour).
Future<T> withBusyDialog<T>(BuildContext context, String message, Future<T> Function(BusyUpdate update) task, {String? hideLabel, String? cancelLabel, VoidCallback? onCancel}) async {
  final state = ValueNotifier<(String, double?, String?)>((message, null, null));
  final navigator = Navigator.of(context, rootNavigator: true);
  late final DialogRoute<void> route;
  route = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      final c = AppColors.of(ctx);
      return PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: c.surface,
          content: ValueListenableBuilder<(String, double?, String?)>(
            valueListenable: state,
            builder: (_, value, __) {
              final (text, progress, detail) = value;
              return Column(mainAxisSize: MainAxisSize.min, children: [
                CircularProgressIndicator(value: progress, color: c.primary),
                const SizedBox(height: 16),
                Text(progress == null ? text : '$text ${(progress * 100).floor()} %', textAlign: TextAlign.center, style: TextStyle(color: c.textPrimary, fontWeight: FontWeight.w700)),
                if (detail != null && detail.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(detail, textAlign: TextAlign.center, style: TextStyle(color: c.textSecondary, fontSize: 12.5)),
                ],
              ]);
            },
          ),
          actions: [
            if (cancelLabel != null && onCancel != null) TextButton(onPressed: onCancel, child: Text(cancelLabel, style: TextStyle(color: c.danger))),
            if (hideLabel != null) TextButton(onPressed: () => navigator.removeRoute(route), child: Text(hideLabel)),
          ],
        ),
      );
    },
  );
  navigator.push(route);
  try {
    return await task((m, [p, d]) => state.value = (m, p, d));
  } finally {
    if (route.isActive) navigator.removeRoute(route);
  }
}
