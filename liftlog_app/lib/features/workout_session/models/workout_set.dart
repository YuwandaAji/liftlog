class WorkoutSet {
  const WorkoutSet({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.setNumber,
    required this.validReps,
    required this.totalReps,
    this.durationSeconds,
    this.weightKg,
    this.formScore,
    this.actualRestSeconds,
  });

  final int id;
  final int exerciseId;
  final String exerciseName;
  final int setNumber;
  final int validReps;
  final int totalReps;
  final int? durationSeconds;
  final double? weightKg;
  final double? formScore; // 0..1
  final int? actualRestSeconds;

  factory WorkoutSet.fromJson(Map<String, dynamic> j) {
    final ex = (j['exercise'] as Map?) ?? const {};
    int? i(String k) => j[k] == null ? null : int.tryParse('${j[k]}');
    double? d(String k) => j[k] == null ? null : double.tryParse('${j[k]}');
    return WorkoutSet(
      id: i('id')!,
      exerciseId: i('exercise_id') ?? 0,
      exerciseName: '${ex['name'] ?? ''}',
      setNumber: i('set_number') ?? 1,
      validReps: i('valid_reps') ?? 0,
      totalReps: i('total_reps') ?? 0,
      durationSeconds: i('duration_seconds'),
      weightKg: d('weight_kg'),
      formScore: d('form_score'),
      actualRestSeconds: i('actual_rest_seconds'),
    );
  }
}