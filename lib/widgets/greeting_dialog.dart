import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/tr.dart';

/// Fenêtre de vœux OBLIGATOIRE : impossible de la fermer pendant [seconds] secondes (compte à rebours),
/// puis le bouton « Continuer » apparaît. [onElapsed] est appelé une seule fois, quand le délai est écoulé.
class GreetingDialog extends StatefulWidget {
  final IconData icon;
  final String eyebrowKey;
  final String titleKey;
  final String name;
  final String messageKey;
  final int seconds;
  final VoidCallback onElapsed;

  const GreetingDialog({
    super.key,
    required this.icon,
    required this.eyebrowKey,
    required this.titleKey,
    required this.name,
    required this.messageKey,
    required this.onElapsed,
    this.seconds = 5,
  });

  @override
  State<GreetingDialog> createState() => _GreetingDialogState();
}

class _GreetingDialogState extends State<GreetingDialog> {
  late int _left = widget.seconds;
  Timer? _timer;

  bool get _ready => _left <= 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left--);
      if (_ready) {
        t.cancel();
        widget.onElapsed();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final green = Colors.greenAccent.shade400;
    return PopScope(
      canPop: _ready, // retour Android bloqué pendant le compte à rebours
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(25),
            border: Border.all(color: green.withOpacity(0.5)),
            boxShadow: [BoxShadow(color: Colors.yellow.withOpacity(0.25), blurRadius: 18)],
          ),
          padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.yellow.shade600,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.yellow.withOpacity(0.4), blurRadius: 15)],
                  ),
                  child: Icon(widget.icon, color: Colors.black, size: 44),
                ),
                const SizedBox(height: 18),
                Text(
                  context.tr(widget.eyebrowKey).toUpperCase(),
                  style: TextStyle(color: green, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 1.6),
                ),
                const SizedBox(height: 8),
                Text(
                  context.tr(widget.titleKey, {'nom': widget.name}),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800, height: 1.2),
                ),
                const SizedBox(height: 14),
                Text(
                  context.tr(widget.messageKey),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 15.5, height: 1.45),
                ),
                const SizedBox(height: 22),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: widget.seconds == 0 ? 1 : (widget.seconds - _left) / widget.seconds,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(green),
                  ),
                ),
                const SizedBox(height: 12),
                if (!_ready)
                  Text(
                    context.tr('Tu pourras fermer dans {n} s', {'n': _left}),
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(context.tr('Continuer'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
