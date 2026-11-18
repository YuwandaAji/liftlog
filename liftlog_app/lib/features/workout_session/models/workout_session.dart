import 'workout_set.dart';

class SessionSummary {
  const SessionSummary({
    required this.setsCount,
    required this.validReps,
    required this.totalReps,
    this.formScore,
    this.durationSeconds,
  });

  final int setsCount;
  final int validReps;
  final int totalReps;
  final double? formScore;
  final int? durationSeconds;

  factory SessionSummary.fromJson(Map<String, dynamic> j) => SessionSummary(
        setsCount: int.tryParse('${j['sets_count'] ?? 0}') ?? 0,
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        totalReps: int.tryParse('${j['total_reps'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
        durationSeconds:
            j['duration_seconds'] == null ? null : int.tryParse('${j['duration_seconds']}'),
      );
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    this.workoutPlanId,
    required this.startedAt,
    this.endedAt,
    this.notes,
    this.sets = const [],
    this.summary,
  });

  final int id;
  final int? workoutPlanId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? notes;
  final List<WorkoutSet> sets;
  final SessionSummary? summary;

  factory WorkoutSession.fromJson(Map<String, dynamic> j) => WorkoutSession(
        id: int.parse('${j['id']}'),
        workoutPlanId:
            j['workout_plan_id'] == null ? null : int.tryParse('${j['workout_plan_id']}'),
        startedAt: DateTime.parse(j['started_at'] as String).toLocal(),
        endedAt: j['ended_at'] == null ? null : DateTime.parse(j['ended_at'] as String).toLocal(),
        notes: j['notes'] as String?,
        sets: ((j['sets'] as List?) ?? const [])
            .map((e) => WorkoutSet.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        summary: j['summary'] == null
            ? null
            : SessionSummary.fromJson(Map<String, dynamic>.from(j['summary'] as Map)),
      );
}