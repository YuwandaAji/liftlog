import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import 'models/session_step.dart';
import 'models/set_result.dart';
import 'models/workout_session.dart';
import 'models/workout_set.dart';
import 'workout_session_repository.dart';

class WorkoutSessionProvider extends ChangeNotifier {
  WorkoutSessionProvider(
    this._repo, {
    required this.steps,
    this.planId,
    this.dayNumber,
    this.planName,
  });

  final WorkoutSessionRepository _repo;
  final List<SessionStep> steps;
  final int? planId;
  final int? dayNumber;
  final String? planName;

  bool loading = true;
  bool saving = false;
  bool finishing = false;
  String? error;

  WorkoutSession? session;
  SessionSummary? summary;
  WorkoutSession? finished;
  DateTime startedAt = DateTime.now();
  final List<WorkoutSet> saved = [];

  /// Gerakan yang panduan kameranya sudah dilihat (selama aplikasi terbuka).
  final Set<int> guideSeen = {};

  int? _pendingRest;

  String _message(Object e) => e is ApiException ? e.message : 'Terjadi kesalahan';

  Future<void> start() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final s = await _repo.start(planId: planId);
      session = s;
      startedAt = s.startedAt;
      saved
        ..clear()
        ..addAll(s.sets);
    } catch (e) {
      error = _message(e);
    }
    loading = false;
    notifyListeners();
  }

  // ---- Progres ----

  int setsDone(SessionStep step) =>
      saved.where((s) => s.exerciseId == step.exercise.id).length;

  List<WorkoutSet> setsFor(SessionStep step) =>
      saved.where((s) => s.exerciseId == step.exercise.id).toList();

  int get stepIndex {
    for (var i = 0; i < steps.length; i++) {
      if (setsDone(steps[i]) < steps[i].targetSets) return i;
    }
    return steps.length;
  }

  bool get allDone => stepIndex >= steps.length;
  SessionStep? get current => allDone ? null : steps[stepIndex];
  int get currentSetNumber => allDone ? 0 : setsDone(steps[stepIndex]) + 1;

  bool get isLastSet =>
      !allDone &&
      stepIndex == steps.length - 1 &&
      currentSetNumber == steps[stepIndex].targetSets;

  List<SessionStep> get upcoming =>
      steps.sublist(math.min(stepIndex + 1, steps.length));

  WorkoutSet? get lastSet => saved.isEmpty ? null : saved.last;

  SessionStep? stepOf(WorkoutSet s) {
    for (final st in steps) {
      if (st.exercise.id == s.exerciseId) return st;
    }
    return null;
  }

  Duration get elapsed => DateTime.now().difference(startedAt);

  // ---- Aksi ----

  /// Dipanggil saat istirahat berakhir; nilainya ikut tersimpan di set berikutnya.
  void rememberRest(int? seconds) {
    if (seconds != null) _pendingRest = seconds;
  }

  Future<bool> saveSet(SetResult r) async {
    final step = current;
    final s = session;
    if (step == null || s == null) return false;
    saving = true;
    error = null;
    notifyListeners();
    try {
      final saved0 = await _repo.saveSet(
        s.id,
        exerciseId: step.exercise.id,
        validReps: r.validReps,
        totalReps: r.totalReps,
        durationSeconds: r.durationSeconds,
        weightKg: step.exercise.isDumbbell ? step.weightKg : null,
        formScore: r.formScore,
        actualRestSeconds: _pendingRest,
      );
      saved.add(saved0);
      _pendingRest = null;
      saving = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = _message(e);
      saving = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> finish() async {
    final s = session;
    if (s == null) return false;
    finishing = true;
    error = null;
    notifyListeners();
    try {
      final done = await _repo.finish(s.id);
      finished = done;
      summary = done.summary;
      finishing = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = _message(e);
      finishing = false;
      notifyListeners();
      return false;
    }
  }

  /// Sesi tanpa set dibuang agar tidak mengotori riwayat.
  Future<void> discardEmpty() async {
    final s = session;
    if (s == null || saved.isNotEmpty) return;
    try {
      await _repo.delete(s.id);
    } catch (_) {}
  }
}