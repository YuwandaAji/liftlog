class HistorySession {
  const HistorySession({
    required this.id,
    required this.startedAt,
    this.planName,
    this.dayNumber,
    required this.setsCount,
    required this.validReps,
    required this.totalReps,
    this.formScore,
    required this.durationSeconds,
    required this.exerciseNames,
  });

  final int id;
  final DateTime startedAt;
  final String? planName;
  final int? dayNumber;
  final int setsCount;
  final int validReps;
  final int totalReps;
  final double? formScore; // 0..1
  final int durationSeconds;
  final List<String> exerciseNames;

  factory HistorySession.fromJson(Map<String, dynamic> j) => HistorySession(
        id: int.parse('${j['id']}'),
        startedAt: DateTime.parse(j['started_at'] as String).toLocal(),
        planName: j['plan_name'] as String?,
        dayNumber: j['day_number'] == null ? null : int.tryParse('${j['day_number']}'),
        setsCount: int.tryParse('${j['sets_count'] ?? 0}') ?? 0,
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        totalReps: int.tryParse('${j['total_reps'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
        durationSeconds: int.tryParse('${j['duration_seconds'] ?? 0}') ?? 0,
        exerciseNames: ((j['exercise_names'] as List?) ?? const []).map((e) => '$e').toList(),
      );

  int get minutes => (durationSeconds / 60).round();

  String get title {
    final p = planName;
    if (p == null) {
      return exerciseNames.length == 1 ? exerciseNames.first : 'Latihan bebas';
    }
    return dayNumber == null ? p : '$p · Hari $dayNumber';
  }
}

class MonthSummary {
  const MonthSummary({
    required this.year,
    required this.month,
    required this.sessions,
    required this.validReps,
    this.formScore,
  });

  final int year;
  final int month;
  final int sessions;
  final int validReps;
  final double? formScore;

  factory MonthSummary.fromJson(Map<String, dynamic> j) => MonthSummary(
        year: int.parse('${j['year']}'),
        month: int.parse('${j['month']}'),
        sessions: int.tryParse('${j['sessions'] ?? 0}') ?? 0,
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
      );
}

class HistoryList {
  const HistoryList({required this.month, required this.sessions});

  final MonthSummary month;
  final List<HistorySession> sessions;

  factory HistoryList.fromJson(Map<String, dynamic> j) => HistoryList(
        month: MonthSummary.fromJson(Map<String, dynamic>.from(j['month'] as Map)),
        sessions: ((j['sessions'] as List?) ?? const [])
            .map((e) => HistorySession.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}