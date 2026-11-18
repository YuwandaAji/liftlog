import '../../core/api_client.dart';
import 'models/workout_session.dart';
import 'models/workout_set.dart';

class WorkoutSessionRepository {
  WorkoutSessionRepository(this._api);

  final ApiClient _api;

  Map<String, dynamic> _map(dynamic d) => Map<String, dynamic>.from(d as Map);

  /// Bila ada sesi belum selesai hari ini, server mengembalikan sesi itu.
  Future<WorkoutSession> start({int? planId}) async {
    final d = await _api.post('/workout-sessions',
        data: {if (planId != null) 'workout_plan_id': planId});
    return WorkoutSession.fromJson(_map(d));
  }

  Future<WorkoutSet> saveSet(
    int sessionId, {
    required int exerciseId,
    required int validReps,
    required int totalReps,
    int? durationSeconds,
    double? weightKg,
    double? formScore,
    int? actualRestSeconds,
  }) async {
    final d = await _api.post('/workout-sessions/$sessionId/sets', data: {
      'exercise_id': exerciseId,
      'valid_reps': validReps,
      'total_reps': totalReps,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (weightKg != null) 'weight_kg': weightKg,
      if (formScore != null) 'form_score': formScore,
      if (actualRestSeconds != null) 'actual_rest_seconds': actualRestSeconds,
    });
    return WorkoutSet.fromJson(_map(d));
  }

  Future<WorkoutSession> finish(int sessionId) async =>
      WorkoutSession.fromJson(_map(await _api.put('/workout-sessions/$sessionId/finish')));

  Future<void> delete(int sessionId) => _api.delete('/workout-sessions/$sessionId');
}