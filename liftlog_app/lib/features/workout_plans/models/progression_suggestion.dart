class ProgressionValues {
  const ProgressionValues({this.weightKg, this.targetReps, this.targetSets});

  final double? weightKg;
  final int? targetReps;
  final int? targetSets;

  factory ProgressionValues.fromJson(Map<String, dynamic> j) =>
      ProgressionValues(
        weightKg: j['weight_kg'] == null
            ? null
            : double.tryParse('${j['weight_kg']}'),
        targetReps: j['target_reps'] == null
            ? null
            : int.tryParse('${j['target_reps']}'),
        targetSets: j['target_sets'] == null
            ? null
            : int.tryParse('${j['target_sets']}'),
      );
}

class ProgressionSuggestion {
  const ProgressionSuggestion({
    required this.planItemId,
    required this.exerciseId,
    required this.exerciseName,
    this.dayNumber,
    required this.action,
    required this.current,
    this.suggested,
    required this.reason,
    required this.sessionsEvaluated,
  });

  final int planItemId;
  final int exerciseId;
  final String exerciseName;
  final int? dayNumber;

  /// increase_weight | increase_reps | add_set | maintain | insufficient_data
  final String action;
  final ProgressionValues current;
  final ProgressionValues? suggested;
  final String reason;
  final int sessionsEvaluated;

  bool get actionable =>
      suggested != null &&
      (action == 'increase_weight' ||
          action == 'increase_reps' ||
          action == 'add_set');

  factory ProgressionSuggestion.fromJson(Map<String, dynamic> j) =>
      ProgressionSuggestion(
        planItemId: int.parse('${j['plan_item_id']}'),
        exerciseId: int.parse('${j['exercise_id']}'),
        exerciseName: '${j['exercise_name'] ?? ''}',
        dayNumber: j['day_number'] == null
            ? null
            : int.tryParse('${j['day_number']}'),
        action: '${j['action'] ?? 'insufficient_data'}',
        current: ProgressionValues.fromJson(
          Map<String, dynamic>.from(j['current'] as Map),
        ),
        suggested: j['suggested'] == null
            ? null
            : ProgressionValues.fromJson(
                Map<String, dynamic>.from(j['suggested'] as Map),
              ),
        reason: '${j['reason'] ?? ''}',
        sessionsEvaluated: int.tryParse('${j['sessions_evaluated'] ?? 0}') ?? 0,
      );
}
