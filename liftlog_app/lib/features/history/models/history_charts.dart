class FormPoint {
  const FormPoint({
    required this.sessionId,
    required this.date,
    required this.title,
    required this.validReps,
    required this.totalReps,
    required this.formScore,
  });

  final int sessionId;
  final DateTime date;
  final String title;
  final int validReps;
  final int totalReps;
  final double formScore; // 0..1

  factory FormPoint.fromJson(Map<String, dynamic> j) => FormPoint(
        sessionId: int.parse('${j['session_id']}'),
        date: DateTime.parse('${j['date']}'),
        title: '${j['title'] ?? 'Latihan'}',
        validReps: int.tryParse('${j['valid_reps'] ?? 0}') ?? 0,
        totalReps: int.tryParse('${j['total_reps'] ?? 0}') ?? 0,
        formScore: double.tryParse('${j['form_score'] ?? 0}') ?? 0,
      );
}

class MuscleShare {
  const MuscleShare({required this.label, required this.sets, required this.percent});

  final String label;
  final int sets;
  final int percent;

  factory MuscleShare.fromJson(Map<String, dynamic> j) => MuscleShare(
        label: '${j['label'] ?? ''}',
        sets: int.tryParse('${j['sets'] ?? 0}') ?? 0,
        percent: int.tryParse('${j['percent'] ?? 0}') ?? 0,
      );
}

class HistoryCharts {
  const HistoryCharts({this.formAvg, required this.trend, required this.muscles});

  final double? formAvg;
  final List<FormPoint> trend;
  final List<MuscleShare> muscles;

  factory HistoryCharts.fromJson(Map<String, dynamic> j) => HistoryCharts(
        formAvg: j['form_avg'] == null ? null : double.tryParse('${j['form_avg']}'),
        trend: ((j['form_trend'] as List?) ?? const [])
            .map((e) => FormPoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        muscles: ((j['muscles'] as List?) ?? const [])
            .map((e) => MuscleShare.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );
}