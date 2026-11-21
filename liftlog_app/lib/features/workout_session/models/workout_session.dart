import 'workout_set.dart';

class ExerciseSummary {
  const ExerciseSummary({
    required this.exerciseId,
    required this.name,
    required this.kind,
    this.cameraPosition,
    required this.setsCount,
    required this.validReps,
    required this.totalReps,
    this.durationSeconds,
    this.formScore,
    this.complete,
    this.type = 'bodyweight',
  });

  final int exerciseId;
  final String name;
  final String kind; // reps | duration
  final String? cameraPosition; // side | front
  final int setsCount;
  final int validReps;
  final int totalReps;
  final int? durationSeconds;
  final double? formScore; // 0..1
  final bool? complete; // null bila tidak ada target rencana
  final String type; // bodyweight | weighted

  bool get isDuration => kind == 'duration';
  bool get isDumbbell => type == 'dumbbell';

  factory ExerciseSummary.fromJson(Map<String, dynamic> j) {
    int i(String k) => int.tryParse('${j[k] ?? 0}') ?? 0;
    return ExerciseSummary(
      exerciseId: i('exercise_id'),
      name: '${j['name'] ?? ''}',
      kind: '${j['kind'] ?? 'reps'}',
      type: '${j['type'] ?? 'bodyweight'}',
      cameraPosition: j['camera_position'] as String?,
      setsCount: i('sets_count'),
      validReps: i('valid_reps'),
      totalReps: i('total_reps'),
      durationSeconds:
          j['duration_seconds'] == null ? null : int.tryParse('${j['duration_seconds']}'),
      formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
      complete: j['complete'] as bool?,
    );
  }
}

class SessionRecord {
  const SessionRecord({
    required this.exerciseName,
    required this.metric,
    required this.value,
    required this.delta,
  });

  final String exerciseName;
  final String metric; // weight | reps
  final double value;
  final double delta;

  bool get isWeight => metric == 'weight';
  

  factory SessionRecord.fromJson(Map<String, dynamic> j) => SessionRecord(
        exerciseName: '${j['exercise_name'] ?? ''}',
        metric: '${j['metric'] ?? 'reps'}',
        value: double.tryParse('${j['value'] ?? 0}') ?? 0,
        delta: double.tryParse('${j['delta'] ?? 0}') ?? 0,
      );
}

class SessionSummary {
  const SessionSummary({
    required this.setsCount,
    required this.validReps,
    required this.totalReps,
    this.formScore,
    this.durationSeconds,
    this.volumeKg = 0,
    this.avgRestSeconds,
    this.dayNumber,
    this.targetPercent,
    this.exercisesPlanned,
    this.exercisesComplete = 0,
    this.exercises = const [],
    this.records = const [],
  });

  final int setsCount;
  final int validReps;
  final int totalReps;
  final double? formScore;
  final int? durationSeconds;
  final double volumeKg;
  final int? avgRestSeconds;
  final int? dayNumber;
  final int? targetPercent;
  final int? exercisesPlanned;
  final int exercisesComplete;
  final List<ExerciseSummary> exercises;
  final List<SessionRecord> records;

  factory SessionSummary.fromJson(Map<String, dynamic> j) {
    int? oi(String k) => j[k] == null ? null : int.tryParse('${j[k]}');
    return SessionSummary(
      setsCount: int.tryParse('${j['sets_count'] ?? 0}') ?? 0,
      validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
      totalReps: int.tryParse('${j['total_reps'] ?? 0}') ?? 0,
      formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
      durationSeconds: oi('duration_seconds'),
      volumeKg: double.tryParse('${j['volume_kg'] ?? 0}') ?? 0,
      avgRestSeconds: oi('avg_rest_seconds'),
      dayNumber: oi('day_number'),
      targetPercent: oi('target_percent'),
      exercisesPlanned: oi('exercises_planned'),
      exercisesComplete: int.tryParse('${j['exercises_complete'] ?? 0}') ?? 0,
      exercises: ((j['exercises'] as List?) ?? const [])
          .map((e) => ExerciseSummary.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      records: ((j['records'] as List?) ?? const [])
          .map((e) => SessionRecord.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
    );
  }
}

class WorkoutSession {
  const WorkoutSession({
    required this.id,
    this.workoutPlanId,
    this.planName,
    required this.startedAt,
    this.endedAt,
    this.notes,
    this.sets = const [],
    this.summary,
  });

  final int id;
  final int? workoutPlanId;
  final String? planName;
  final DateTime startedAt;
  final DateTime? endedAt;
  final String? notes;
  final List<WorkoutSet> sets;
  final SessionSummary? summary;

  factory WorkoutSession.fromJson(Map<String, dynamic> j) => WorkoutSession(
        id: int.parse('${j['id']}'),
        workoutPlanId:
            j['workout_plan_id'] == null ? null : int.tryParse('${j['workout_plan_id']}'),
        planName: (j['plan'] as Map?)?['name'] as String?,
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