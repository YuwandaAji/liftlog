import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class RestTimerProvider extends ChangeNotifier {
  DateTime? _startedAt;
  DateTime? _endsAt;
  int _targetSeconds = 0;
  bool _alerted = false;
  Timer? _ticker;
  VoidCallback? onFinished;

  bool get isActive => _startedAt != null;
  int get targetSeconds => _targetSeconds;

  Duration get remaining {
    final end = _endsAt;
    if (end == null) return Duration.zero;
    final d = end.difference(DateTime.now());
    return d.isNegative ? Duration.zero : d;
  }

  double get fractionLeft => _targetSeconds <= 0
      ? 0
      : (remaining.inMilliseconds / (_targetSeconds * 1000)).clamp(0.0, 1.0).toDouble();

  void start(int seconds) {
    final now = DateTime.now();
    _startedAt = now;
    _endsAt = now.add(Duration(seconds: seconds));
    _targetSeconds = seconds;
    _alerted = false;
    _runTicker();
    notifyListeners();
  }

  void extend(int seconds) {
    if (!isActive) return;
    final now = DateTime.now();
    final base = _endsAt!.isAfter(now) ? _endsAt! : now;
    _endsAt = base.add(Duration(seconds: seconds));
    _targetSeconds += seconds;
    _alerted = false;
    _runTicker();
    notifyListeners();
  }

  /// Mengakhiri istirahat. Mengembalikan lama istirahat sebenarnya (detik),
  /// atau null bila timer tidak aktif.
  int? stop() {
    final s = _startedAt;
    if (s == null) return null;
    final elapsed = DateTime.now().difference(s).inSeconds;
    _ticker?.cancel();
    _ticker = null;
    _startedAt = null;
    _endsAt = null;
    _targetSeconds = 0;
    notifyListeners();
    return elapsed;
  }

  void _runTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) => _tick());
  }

  void _tick() {
    if (remaining == Duration.zero && !_alerted) {
      _alerted = true;
      _ticker?.cancel();
      _ticker = null;
      _alert();
    }
    notifyListeners();
  }

  Future<void> _alert() async {
    onFinished?.call();
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.click);
    await Future<void>.delayed(const Duration(milliseconds: 350));
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}