import '../../core/api_client.dart';
import 'models/profile.dart';
import 'models/profile_overview.dart';

class ProfileRepository {
  ProfileRepository(this._api);
  final ApiClient _api;

  Future<Profile> fetch() async => Profile.fromJson(await _api.get('/profile'));

  Future<ProfileOverview> overview() async => ProfileOverview.fromJson(
      Map<String, dynamic>.from(await _api.get('/profile/overview') as Map));

  /// Menyimpan hasil onboarding. `level` dihitung server dari experience + frequency.
  /// `training_weekdays` hanya mengisi `training_days_count`; hari-harinya
  /// disimpan di plan_schedules saat rencana dibuat.
  Future<void> saveOnboarding({
    required String goal,
    required int experience,
    required int frequency,
    required List<int> trainingWeekdays,
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
  }) async {
    await _api.put('/profile', data: {
      'goal': goal,
      'experience': experience,
      'frequency': frequency,
      'training_weekdays': trainingWeekdays,
      'weight_kg': weightKg,
      'height_cm': heightCm,
      'age': age,
      'gender': gender,
      'activity_level': activityLevel,
    });
  }

  /// Data diri: hanya data tubuh. Bila server menolak karena field lain wajib (422),
  /// ProfileController perlu dilonggarkan (lihat catatan).
  Future<void> updateBody({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
  }) async {
    await _api.put('/profile', data: {
      'weight_kg': weightKg,
      'height_cm': heightCm,
      'age': age,
      'gender': gender,
      'activity_level': activityLevel,
    });
  }
}