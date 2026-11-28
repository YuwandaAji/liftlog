String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

enum DayStatus { none, planned, done, needsAttention, missed, extra }

class CalendarSession {
  const CalendarSession({
    required this.id,
    required this.title,
    required this.validReps,
    this.formScore,
    required this.minutes,
  });

  final int id;
  final String title;
  final int validReps;
  final double? formScore;
  final int minutes;

  factory CalendarSession.fromJson(Map<String, dynamic> j) => CalendarSession(
        id: int.parse('${j['id']}'),
        title: '${j['title'] ?? 'Latihan'}',
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
        minutes: int.tryParse('${j['minutes'] ?? 0}') ?? 0,
      );
}

class CalendarDay {
  const CalendarDay({
    required this.date,
    required this.scheduled,
    required this.sessionCount,
    this.formScore,
    this.sessions = const [],
  });

  final DateTime date;
  final bool scheduled;
  final int sessionCount;
  final double? formScore;
  final List<CalendarSession> sessions;

  factory CalendarDay.fromJson(Map<String, dynamic> j) => CalendarDay(
        date: DateTime.parse('${j['date']}'),
        scheduled: j['terjadwal'] == true,
        sessionCount: int.tryParse('${j['jumlah_sesi'] ?? 0}') ?? 0,
        formScore: j['skor_form'] == null ? null : double.tryParse('${j['skor_form']}'),
        sessions: ((j['sessions'] as List?) ?? const [])
            .map((e) => CalendarSession.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  /// Status akhir dihitung di sini (aturan penanda kalender di CONTEXT.md).
  DayStatus statusAt(DateTime now) {
    final d = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);

    if (sessionCount > 0) {
      if (!scheduled) return DayStatus.extra;
      return (formScore != null && formScore! < 0.8)
          ? DayStatus.needsAttention
          : DayStatus.done;
    }
    if (!scheduled) return DayStatus.none;
    return d.isBefore(today) ? DayStatus.missed : DayStatus.planned;
  }
}

class CalendarSummary {
  const CalendarSummary({required this.sessions, required this.target, this.formScore});

  final int sessions;
  final int target;
  final double? formScore;

  factory CalendarSummary.fromJson(Map<String, dynamic> j) => CalendarSummary(
        sessions: int.tryParse('${j['sessions'] ?? 0}') ?? 0,
        target: int.tryParse('${j['target'] ?? 0}') ?? 0,
        formScore: j['form_score'] == null ? null : double.tryParse('${j['form_score']}'),
      );
}

class MonthCalendar {
  MonthCalendar({required this.month, required this.days, required this.summary})
      : _byKey = {for (final d in days) dateKey(d.date): d};

  final DateTime month; // tanggal 1
  final List<CalendarDay> days;
  final CalendarSummary summary;
  final Map<String, CalendarDay> _byKey;

  CalendarDay? dayOf(DateTime d) => _byKey[dateKey(d)];

  factory MonthCalendar.fromJson(Map<String, dynamic> j) {
    final parts = '${j['month']}'.split('-');
    return MonthCalendar(
      month: DateTime(int.parse(parts[0]), int.parse(parts[1])),
      days: ((j['days'] as List?) ?? const [])
          .map((e) => CalendarDay.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      summary: CalendarSummary.fromJson(Map<String, dynamic>.from(j['summary'] as Map)),
    );
  }
}