import '../../exercises/models/exercise.dart';
import '../../workout_plans/models/plan_item.dart';
import 'workout_set.dart';

class SessionStep {
  const SessionStep({
    required this.exercise,
    required this.targetSets,
    this.targetReps,
    this.targetDurationSeconds,
    this.weightKg,
    required this.restSeconds,
    this.restAfterSeconds,
  });

  final Exercise exercise;
  final int targetSets;
  final int? targetReps;
  final int? targetDurationSeconds;
  final double? weightKg;
  final int restSeconds;
  final int? restAfterSeconds;

  int get restBetweenExercises => restAfterSeconds ?? restSeconds;

  factory SessionStep.fromPlanItem(PlanItem i) => SessionStep(
        exercise: i.exercise!,
        targetSets: i.targetSets,
        targetReps: i.targetReps,
        targetDurationSeconds: i.targetDurationSeconds,
        weightKg: i.weightKg,
        restSeconds: i.restSeconds,
        restAfterSeconds: i.restAfterSeconds,
      );

  /// Latihan bebas: satu gerakan, 3 set, nilai awal sederhana.
  factory SessionStep.free(Exercise e) => SessionStep(
        exercise: e,
        targetSets: 3,
        targetReps: e.isDuration ? null : 10,
        targetDurationSeconds: e.isDuration ? 30 : null,
        restSeconds: e.isDumbbell ? 90 : 60,
      );

  bool get isDuration => exercise.isDuration;
  String get name => exercise.name;
  String get typeBadge => exercise.isDumbbell ? 'DUMBBELL' : 'BEBAN TUBUH';

  /// "10 Rep" / "30 Detik"
  String get perSetLabel =>
      isDuration ? '${targetDurationSeconds ?? 0} Detik' : '${targetReps ?? 0} Rep';

  /// "3 Set × 8 Rep"
  String get planLabel => '$targetSets Set × $perSetLabel';

  String get loadLabel {
    if (!exercise.isDumbbell) return 'Beban tubuh';
    final w = weightKg;
    if (w == null || w <= 0) return 'Dumbbell';
    return '${_kg(w)} kg';
  }

  /// "3 Set × 10 Rep · 14 kg · Jeda 90 Detik"
  String get detailLabel => [
        planLabel,
        if (exercise.isDumbbell) loadLabel,
        'Jeda $restSeconds Detik',
      ].join(' · ');

  bool isReached(WorkoutSet s) => isDuration
      ? (s.durationSeconds ?? 0) >= (targetDurationSeconds ?? 0)
      : s.validReps >= (targetReps ?? 0);

  static String _kg(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');
}