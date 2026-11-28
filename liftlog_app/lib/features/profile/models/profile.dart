import '../../../core/utils/body_calculator.dart';

class Profile {
  const Profile({
    this.goal,
    this.level,
    this.weightKg,
    this.heightCm,
    this.age,
    this.gender,
    this.activityFactor,
    this.trainingDaysCount,
  });

  final String? goal;
  final String? level;
  final double? weightKg;
  final double? heightCm;
  final int? age;
  final String? gender;
  final double? activityFactor;
  final int? trainingDaysCount;

  /// Menerima respons langsung `{...}` maupun `{profile: {...}}`.
  factory Profile.fromJson(dynamic json) {
    final map = (json is Map && json['profile'] is Map) ? json['profile'] as Map : json as Map;
    double? d(String k) => map[k] == null ? null : double.tryParse('${map[k]}');
    int? i(String k) => map[k] == null ? null : int.tryParse('${map[k]}');
    return Profile(
      goal: map['goal'] as String?,
      level: map['level'] as String?,
      weightKg: d('weight_kg'),
      heightCm: d('height_cm'),
      age: i('age'),
      gender: map['gender'] as String?,
      activityFactor: d('activity_factor'),
      trainingDaysCount: i('training_days_count'),
    );
  }

  /// sedentary | light | moderate | active (dari activity_factor), null bila tidak dikenali.
  String? get activityLevel {
    final f = activityFactor;
    if (f == null) return null;
    if ((f - 1.2).abs() < 0.01) return 'sedentary';
    if ((f - 1.375).abs() < 0.01) return 'light';
    if ((f - 1.55).abs() < 0.01) return 'moderate';
    if ((f - 1.725).abs() < 0.01) return 'active';
    return null;
  }

  /// null bila data tubuh belum lengkap.
  BodyNeeds? get needs {
    final w = weightKg, h = heightCm, a = age, g = gender, f = activityFactor;
    if (w == null || h == null || a == null || g == null || f == null) return null;
    return BodyCalculator.calculate(
      weightKg: w,
      heightCm: h,
      age: a,
      gender: g,
      activityFactor: f,
    );
  }
}