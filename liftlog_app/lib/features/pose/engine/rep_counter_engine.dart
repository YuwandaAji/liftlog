import 'dart:math' as math;
import 'form_score.dart';

enum CounterMode {
  /// Dua zona sudut (lutut, siku, lengan-badan, dst.).
  zone,

  /// Crunch: selisih dari baseline berbaring yang dikalibrasi di awal set.
  baselineDelta,

  /// Plank: timer berjalan hanya saat sudut berada di rentang lower..upper.
  durationRange,
}

enum RepEvent { none, valid, partial }

enum _Zone { low, mid, high }

/// Pemeriksaan form tambahan: satu sudut lain (mis. garis bahu-pinggul-kaki
/// pada push-up) yang harus tetap di rentang [min, max] selama satu siklus rep.
/// Dilanggar selama [minFrames] frame berturut-turut = rep tidak valid.
class FormCheck {
  const FormCheck({
    required this.id,
    required this.min,
    required this.max,
    required this.cue,
    this.minFrames = 4,
  });

  final String id;
  final double min;
  final double max;
  final String cue; // kalimat umpan balik ("Luruskan pinggul")
  final int minFrames;

  bool passes(double angle) => angle >= min && angle <= max;
}

class EngineConfig {
  const EngineConfig({
    required this.mode,
    required this.lowerAngle,
    required this.upperAngle,
    this.smoothingAlpha = 0.5,
    this.minExcursionFraction = 0.25,
    this.baselineFrames = 15,
    this.maxGapMs = 1000,
    this.checks = const [],
  });

  final CounterMode mode;

  /// zone: batas zona sudut kecil (sudut <= nilai ini).
  /// baselineDelta: pengurangan sudut minimal agar rep valid.
  /// durationRange: batas bawah rentang timer.
  final double lowerAngle;

  /// zone: batas zona sudut besar (sudut >= nilai ini).
  /// baselineDelta: toleransi untuk dianggap kembali ke baseline.
  /// durationRange: batas atas rentang timer.
  final double upperAngle;

  /// Penghalus EMA: 1 = tanpa penghalusan, makin kecil makin halus.
  final double smoothingAlpha;

  /// Gerak keluar zona awal baru dihitung "kurang" bila menempuh minimal
  /// bagian ini dari lebar rentang (mengabaikan getaran kecil di sekitar ambang).
  final double minExcursionFraction;

  final int baselineFrames; // jumlah frame kalibrasi crunch
  final int maxGapMs; // batas selisih waktu antar frame yang dihitung timer plank

  /// Pemeriksaan form tambahan (tidak dipakai mode durasi).
  final List<FormCheck> checks;

  /// Memilih mode dari baris tabel `exercises`.
  /// Catatan: crunch dikenali dari namanya karena tabel belum punya kolom mode.
  factory EngineConfig.fromExercise({
    required String name,
    required String kind, // reps | duration
    required double lowerAngle,
    required double upperAngle,
    double smoothingAlpha = 0.5,
    List<FormCheck> checks = const [],
  }) {
    final mode = kind == 'duration'
        ? CounterMode.durationRange
        : (name.trim().toLowerCase() == 'crunch'
            ? CounterMode.baselineDelta
            : CounterMode.zone);
    return EngineConfig(
      mode: mode,
      lowerAngle: lowerAngle,
      upperAngle: upperAngle,
      smoothingAlpha: smoothingAlpha,
      checks: checks,
    );
  }
}

class RepCounterEngine {
  RepCounterEngine(this.config);

  final EngineConfig config;

  int totalReps = 0;
  int validReps = 0;
  int _heldMs = 0;
  bool inRange = false; // khusus durationRange: sedang dalam rentang yang benar

  double? _smoothed;

  // zone
  _Zone? _start; // zona awal = zona pertama yang tercapai
  bool _away = false;
  bool _reachedOpposite = false;
  double _excursion = 0;

  // baselineDelta
  final List<double> _baselineSamples = [];
  double? _baseline;
  double _maxDelta = 0;

  // durationRange
  DateTime? _lastAt;
  bool _lastInRange = false;

  // pemeriksaan form (per siklus rep)
  final Map<String, double> _smoothedChecks = {};
  final Map<String, int> _runs = {};
  final List<FormCheck> _cycleFaults = [];
  String? _lastFaultCue;

  double? get formScore => computeFormScore(validReps, totalReps);
  Duration get heldDuration => Duration(milliseconds: _heldMs);
  bool get isCalibrating => config.mode == CounterMode.baselineDelta && _baseline == null;

  /// Umpan balik rep terakhir yang gagal karena pemeriksaan form
  /// (null bila rep terakhir valid atau hanya kurang dalam).
  String? get lastFaultCue => _lastFaultCue;

  void reset() {
    totalReps = 0;
    validReps = 0;
    _heldMs = 0;
    inRange = false;
    _smoothed = null;
    _start = null;
    _away = false;
    _reachedOpposite = false;
    _excursion = 0;
    _baselineSamples.clear();
    _baseline = null;
    _maxDelta = 0;
    _lastAt = null;
    _lastInRange = false;
    _smoothedChecks.clear();
    _runs.clear();
    _cycleFaults.clear();
    _lastFaultCue = null;
  }

  /// Masukkan satu sudut per frame. Mengembalikan [RepEvent.valid] atau
  /// [RepEvent.partial] saat satu siklus selesai, selain itu [RepEvent.none].
  /// [checkAngles] = sudut tambahan per `FormCheck.id` (boleh kosong atau
  /// sebagian bila sendi tidak terbaca). [at] dipakai mode durasi.
  RepEvent update(double angle, {Map<String, double>? checkAngles, DateTime? at}) {
    if (angle.isNaN) return RepEvent.none;

    final prev = _smoothed;
    final a = prev == null
        ? angle
        : config.smoothingAlpha * angle + (1 - config.smoothingAlpha) * prev;
    _smoothed = a;

    // Pemeriksaan form hanya berlaku saat siklus rep sedang berjalan.
    final wasAway = _away;
    if (wasAway && checkAngles != null && config.mode != CounterMode.durationRange) {
      _evaluateChecks(checkAngles);
    }

    var event = switch (config.mode) {
      CounterMode.zone => _updateZone(a),
      CounterMode.baselineDelta => _updateBaseline(a),
      CounterMode.durationRange => _updateDuration(a, at ?? DateTime.now()),
    };

    if (wasAway && !_away) {
      // satu siklus berakhir
      if (_cycleFaults.isNotEmpty && event != RepEvent.none) {
        if (event == RepEvent.valid) event = RepEvent.partial;
        _lastFaultCue = _cycleFaults.first.cue;
      } else {
        _lastFaultCue = null;
      }
      _cycleFaults.clear();
      _runs.clear();
      _smoothedChecks.clear();
    }

    return _count(event);
  }

  void _evaluateChecks(Map<String, double> angles) {
    for (final c in config.checks) {
      final raw = angles[c.id];
      if (raw == null || raw.isNaN) continue;

      final prev = _smoothedChecks[c.id];
      final v = prev == null
          ? raw
          : config.smoothingAlpha * raw + (1 - config.smoothingAlpha) * prev;
      _smoothedChecks[c.id] = v;

      if (c.passes(v)) {
        _runs[c.id] = 0;
      } else {
        final n = (_runs[c.id] ?? 0) + 1;
        _runs[c.id] = n;
        if (n >= c.minFrames && !_cycleFaults.contains(c)) _cycleFaults.add(c);
      }
    }
  }

  RepEvent _updateZone(double a) {
    final lower = config.lowerAngle, upper = config.upperAngle;
    final zone = a <= lower ? _Zone.low : (a >= upper ? _Zone.high : _Zone.mid);

    if (_start == null) {
      if (zone != _Zone.mid) _start = zone;
      return RepEvent.none;
    }

    final opposite = _start == _Zone.low ? _Zone.high : _Zone.low;

    if (zone == _start) {
      if (!_away) return RepEvent.none;
      final minExcursion = config.minExcursionFraction * (upper - lower).abs();
      final event = _reachedOpposite
          ? RepEvent.valid
          : (_excursion >= minExcursion ? RepEvent.partial : RepEvent.none);
      _away = false;
      _reachedOpposite = false;
      _excursion = 0;
      return event;
    }

    if (!_away) {
      _away = true;
      _excursion = 0;
      _reachedOpposite = false;
    }
    final startThreshold = _start == _Zone.low ? lower : upper;
    _excursion = math.max(_excursion, (a - startThreshold).abs());
    if (zone == opposite) _reachedOpposite = true;
    return RepEvent.none;
  }

  RepEvent _updateBaseline(double a) {
    if (_baseline == null) {
      _baselineSamples.add(a);
      if (_baselineSamples.length >= config.baselineFrames) {
        _baseline = _baselineSamples.reduce((x, y) => x + y) / _baselineSamples.length;
      }
      return RepEvent.none;
    }

    final delta = _baseline! - a; // sudut mengecil saat crunch
    final required = config.lowerAngle;
    final tolerance = config.upperAngle;

    if (!_away) {
      if (delta > tolerance) {
        _away = true;
        _maxDelta = delta;
      }
      return RepEvent.none;
    }

    _maxDelta = math.max(_maxDelta, delta);
    if (delta <= tolerance) {
      final event = _maxDelta >= required
          ? RepEvent.valid
          : (_maxDelta >= required * 0.5 ? RepEvent.partial : RepEvent.none);
      _away = false;
      _maxDelta = 0;
      return event;
    }
    return RepEvent.none;
  }

  RepEvent _updateDuration(double a, DateTime at) {
    final last = _lastAt;
    if (last != null && _lastInRange) {
      final dt = at.difference(last).inMilliseconds;
      _heldMs += math.min(math.max(dt, 0), config.maxGapMs);
    }
    _lastAt = at;
    inRange = a >= config.lowerAngle && a <= config.upperAngle;
    _lastInRange = inRange;
    return RepEvent.none;
  }

  RepEvent _count(RepEvent event) {
    if (event == RepEvent.valid) {
      validReps++;
      totalReps++;
    } else if (event == RepEvent.partial) {
      totalReps++;
    }
    return event;
  }
}