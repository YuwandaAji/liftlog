class LastSession {
  const LastSession({
    required this.id,
    required this.startedAt,
    required this.title,
    required this.validReps,
    this.formScore,
    required this.durationSeconds,
    required this.volumeKg,
  });

  final int id;
  final DateTime startedAt;
  final String title;
  final int validReps;
  final double? formScore;
  final int durationSeconds;
  final double volumeKg;

  factory LastSession.fromJson(Map<String, dynamic> j) => LastSession(
        id: int.parse('${j['id']}'),
        startedAt: DateTime.parse('${j['started_at']}').toLocal(),
        title: '${j['title'] ?? 'Latihan'}',
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
        durationSeconds: int.tryParse('${j['duration_seconds'] ?? 0}') ?? 0,
        volumeKg: double.tryParse('${j['volume_kg'] ?? 0}') ?? 0,
      );
}

class ProfileOverview {
  const ProfileOverview({
    required this.name,
    this.joinedAt,
    required this.streakDays,
    required this.bestStreakDays,
    this.lastSession,
  });

  final String name;
  final DateTime? joinedAt;
  final int streakDays;
  final int bestStreakDays;
  final LastSession? lastSession;

  factory ProfileOverview.fromJson(Map<String, dynamic> j) => ProfileOverview(
        name: '${j['name'] ?? ''}',
        joinedAt: j['joined_at'] == null ? null : DateTime.tryParse('${j['joined_at']}')?.toLocal(),
        streakDays: int.tryParse('${j['streak_days'] ?? 0}') ?? 0,
        bestStreakDays: int.tryParse('${j['best_streak_days'] ?? 0}') ?? 0,
        lastSession: j['last_session'] == null
            ? null
            : LastSession.fromJson(Map<String, dynamic>.from(j['last_session'] as Map)),
      );
}