import '../../core/api_client.dart';
import '../exercises/models/exercise.dart';
import 'models/plan_detail.dart';
import 'models/program_template.dart';
import 'models/workout_plan.dart';
import 'models/progression_suggestion.dart';

class WorkoutPlanRepository {
  WorkoutPlanRepository(this._api);
  final ApiClient _api;

  Future<Recommendation> recommendation() async {
    final res = await _api.get('/recommendation');
    return Recommendation(
      match: res['match'] as String,
      template: ProgramTemplate.fromJson(Map<String, dynamic>.from(res['template'] as Map)),
    );
  }

  Future<List<ProgramTemplate>> templates() async {
    final res = await _api.get('/program-templates');
    return (res as List)
        .map((e) => ProgramTemplate.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Menyalin template ke rencana aktif. `weekdays`: Senin = 1.
  Future<void> generate({required List<int> weekdays, required int templateId}) async {
    await _api.post('/workout-plans/generate', data: {
      'weekdays': weekdays,
      'template_id': templateId,
    });
  }

  Future<TodayWorkout> today() async {
    final res = await _api.get('/workout-plans/today');
    return TodayWorkout.fromJson(Map<String, dynamic>.from(res as Map));
  }

  /// Rencana aktif lengkap dengan item dan jadwal; null bila belum ada rencana.
  Future<PlanDetail?> activePlan() async {
    final t = await _api.get('/workout-plans/today') as Map;
    final plan = t['plan'];
    if (plan == null) return null;
    final id = int.parse('${(plan as Map)['id']}');
    final res = await _api.get('/workout-plans/$id');
    return PlanDetail.fromJson(Map<String, dynamic>.from(res as Map));
  }

  Future<List<Exercise>> exercises() async {
    final res = await _api.get('/exercises');
    return (res as List)
        .map((e) => Exercise.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Memindahkan hari latihan (jumlah hari harus sama dengan program).
  Future<void> setSchedule(int planId, List<int> weekdays) async {
    await _api.put('/workout-plans/$planId/schedule', data: {'weekdays': weekdays});
  }

  Future<void> addItem(int planId, {required int exerciseId, required int dayNumber}) async {
    await _api.post('/workout-plans/$planId/items', data: {
      'exercise_id': exerciseId,
      'day_number': dayNumber,
    });
  }

  Future<void> updateItem(
    int itemId, {
    int? targetSets,
    int? targetReps,
    int? targetDurationSeconds,
    double? weightKg,
    int? restSeconds,
    int? restAfterSeconds,
  }) async {
    await _api.put('/plan-items/$itemId', data: {
      if (targetSets != null) 'target_sets': targetSets,
      if (targetReps != null) 'target_reps': targetReps,
      if (targetDurationSeconds != null) 'target_duration_seconds': targetDurationSeconds,
      if (weightKg != null) 'weight_kg': weightKg,
      if (restSeconds != null) 'rest_seconds': restSeconds,
      if (restAfterSeconds != null) 'rest_after_seconds': restAfterSeconds,
    });
  }

  /// Urutan baru satu hari: semua id item hari itu.
  Future<void> reorder(int planId, int day, List<int> itemIds) async {
    await _api.put('/workout-plans/$planId/days/$day/order', data: {'item_ids': itemIds});
  }
  Future<void> deleteItem(int itemId) async {
    await _api.delete('/plan-items/$itemId');
  }

  Future<List<ProgressionSuggestion>> progression(int planId) async {
    final res = await _api.get('/workout-plans/$planId/progression');
    return (res as List)
        .map((e) => ProgressionSuggestion.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  } 
}