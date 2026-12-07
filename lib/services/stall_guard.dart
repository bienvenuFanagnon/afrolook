import 'dart:async';

/// Surveille une tâche longue qui annonce son avancement (compression, envoi) : si l'avancement ne monte plus pendant
/// [stall], ou après [max] au total, [onStall] est appelé une seule fois. Sans cela, une tâche figée fait tourner le
/// bouton « Publier » indéfiniment.
class StallGuard {
  StallGuard({required this.stall, required this.onStall, Duration? max}) {
    _arm();
    if (max != null) _maxTimer = Timer(max, _fire);
  }

  final Duration stall;
  final void Function() onStall;
  Timer? _stallTimer;
  Timer? _maxTimer;
  double _best = 0;
  bool _done = false;

  /// À appeler à chaque avancement annoncé. Une valeur qui ne monte pas ne repousse pas l'échéance.
  void progress(double value) {
    if (_done || value <= _best) return;
    _best = value;
    _arm();
  }

  /// La tâche est terminée (ou ne peut plus avancer d'elle-même) : plus de surveillance.
  void stop() {
    _done = true;
    _stallTimer?.cancel();
    _maxTimer?.cancel();
  }

  void _arm() {
    _stallTimer?.cancel();
    _stallTimer = Timer(stall, _fire);
  }

  void _fire() {
    if (_done) return;
    stop();
    onStall();
  }
}
