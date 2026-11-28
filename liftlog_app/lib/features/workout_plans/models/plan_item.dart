import '../../exercises/models/exercise.dart';

class PlanItem {
  const PlanItem({
    required this.id,
    required this.dayNumber,
    required this.position,
    required this.targetSets,
    this.targetReps,
    this.targetDurationSeconds,
    this.weightKg,
    required this.restSeconds,
    this.restAfterSeconds,
    required this.exerciseName,
    required this.exerciseType,
    required this.exerciseKind,
    this.cameraPosition,
    this.exerciseId = 0,
    this.exercise,
  });

  final int id;
  final int dayNumber;
  final int position;
  final int targetSets;
  final int? targetReps;
  final int? targetDurationSeconds;
  final double? weightKg;
  final int restSeconds; // antar set
  final int? restAfterSeconds; // setelah gerakan ini, sebelum gerakan berikutnya
  final String exerciseName;
  final String exerciseType; // bodyweight | dumbbell
  final String exerciseKind; // reps | duration
  final String? cameraPosition; // side | front
  final int exerciseId;
  final Exercise? exercise;

  factory PlanItem.fromJson(Map<String, dynamic> j) {
    final ex = (j['exercise'] as Map?) ?? const {};
    int? i(String k) => j[k] == null ? null : int.tryParse('${j[k]}');
    return PlanItem(
      id: i('id')!,
      dayNumber: i('day_number')!,
      position: i('position')!,
      targetSets: i('target_sets')!,
      targetReps: i('target_reps'),
      targetDurationSeconds: i('target_duration_seconds'),
      weightKg: j['weight_kg'] == null ? null : double.tryParse('${j['weight_kg']}'),
      restSeconds: i('rest_seconds') ?? 60,
      restAfterSeconds: i('rest_after_seconds'),
      exerciseName: (ex['name'] ?? '') as String,
      exerciseType: (ex['type'] ?? '') as String,
      exerciseKind: (ex['kind'] ?? '') as String,
      cameraPosition: ex['camera_position'] as String?,
      exerciseId: i('exercise_id') ?? int.tryParse('${ex['id'] ?? 0}') ?? 0,
      exercise: ex.containsKey('id') && ex.containsKey('joint_a')
          ? Exercise.fromJson(Map<String, dynamic>.from(ex))
          : null,
    );
  }

  /// Jeda ke gerakan berikutnya; bila belum diatur, sama dengan jeda antar set.
  int get effectiveRestAfter => restAfterSeconds ?? restSeconds;

  /// "3 × 10" atau "3 × 30s"
  String get targetLabel => targetDurationSeconds != null
      ? '$targetSets × ${targetDurationSeconds}s'
      : '$targetSets × ${targetReps ?? '-'}';

  String get cameraText => switch (cameraPosition) {
        'side' => 'SAMPING',
        'front' => 'DEPAN',
        _ => '',
      };
}