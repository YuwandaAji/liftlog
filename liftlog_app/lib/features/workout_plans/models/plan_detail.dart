import 'plan_item.dart';
import 'plan_schedule.dart';

class PlanDetail {
  const PlanDetail({
    required this.id,
    required this.name,
    required this.daysPerWeek,
    required this.schedules,
    required this.items,
  });

  final int id;
  final String name;
  final int daysPerWeek;
  final List<PlanSchedule> schedules; // urut menurut nomor hari
  final List<PlanItem> items;

  factory PlanDetail.fromJson(Map<String, dynamic> j) => PlanDetail(
        id: int.parse('${j['id']}'),
        name: '${j['name'] ?? ''}',
        daysPerWeek: int.tryParse('${j['days_per_week'] ?? 0}') ?? 0,
        schedules: ((j['schedules'] as List?) ?? const [])
            .map((e) => PlanSchedule.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
          ..sort((a, b) => a.dayNumber.compareTo(b.dayNumber)),
        items: ((j['items'] as List?) ?? const [])
            .map((e) => PlanItem.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
      );

  int get dayCount => schedules.isNotEmpty ? schedules.length : daysPerWeek;

  /// Hari kalender (Senin = 1) yang dipilih, terurut.
  List<int> get weekdays => (schedules.map((s) => s.weekday).toList())..sort();

  int? weekdayOf(int dayNumber) {
    for (final s in schedules) {
      if (s.dayNumber == dayNumber) return s.weekday;
    }
    return null;
  }

  List<PlanItem> itemsOfDay(int day) =>
      items.where((i) => i.dayNumber == day).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
}

const _lowerBody = {'Squat', 'Dumbbell Squat'};
const _coreMoves = {'Crunch', 'Forearm Plank'};

/// Judul sesi dari nama gerakan (sama dengan `dayTitle` untuk template).
String planDayTitle(Iterable<PlanItem> items) {
  final names = items.map((i) => i.exerciseName).toSet();
  final lower = names.any(_lowerBody.contains);
  final core = names.any(_coreMoves.contains);
  final upper = names.any((n) => !_lowerBody.contains(n) && !_coreMoves.contains(n));
  if (lower && upper) return 'FULL BODY';
  if (lower) return core ? 'KAKI & INTI' : 'KAKI';
  if (upper) return core ? 'ATAS & INTI' : 'BADAN ATAS';
  return 'INTI';
}