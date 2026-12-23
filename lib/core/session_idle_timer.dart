import 'dart:async';

class SessionIdleTimer {
  static const timeout = Duration(minutes: 5);

  final void Function() onTimeout;
  final DateTime Function() _now;
  DateTime? _lastActivity;
  Timer? _timer;
  bool _foreground = false;

  SessionIdleTimer({required this.onTimeout, DateTime Function()? now})
    : _now = now ?? DateTime.now;

  void start() {
    _lastActivity = _now();
    _schedule();
  }

  void stop() {
    _lastActivity = null;
    _timer?.cancel();
    _timer = null;
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    _schedule();
  }

  void recordActivity() {
    final lastActivity = _lastActivity;
    if (!_foreground || lastActivity == null) return;
    final now = _now();
    if (_remaining(lastActivity, now) <= Duration.zero) {
      _expire();
      return;
    }
    _lastActivity = now;
  }

  void _schedule() {
    _timer?.cancel();
    _timer = null;
    final lastActivity = _lastActivity;
    if (!_foreground || lastActivity == null) return;

    final remaining = _remaining(lastActivity, _now());
    if (remaining <= Duration.zero) {
      _expire();
    } else {
      _timer = Timer(remaining, _schedule);
    }
  }

  Duration _remaining(DateTime lastActivity, DateTime now) {
    final elapsed = now.difference(lastActivity);
    return elapsed.isNegative ? Duration.zero : timeout - elapsed;
  }

  void _expire() {
    stop();
    onTimeout();
  }
}
