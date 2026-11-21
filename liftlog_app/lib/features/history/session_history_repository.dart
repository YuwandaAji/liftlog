import '../../core/api_client.dart';
import '../workout_session/models/workout_session.dart';
import 'models/history_charts.dart';
import 'models/history_list.dart';

class SessionHistoryRepository {
  SessionHistoryRepository(this._api);

  final ApiClient _api;

  Map<String, dynamic> _map(dynamic d) => Map<String, dynamic>.from(d as Map);

  Future<HistoryList> list() async => HistoryList.fromJson(_map(await _api.get('/workout-sessions')));

  Future<HistoryCharts> charts() async =>
      HistoryCharts.fromJson(_map(await _api.get('/history/charts')));

  Future<WorkoutSession> detail(int id) async =>
      WorkoutSession.fromJson(_map(await _api.get('/workout-sessions/$id')));

  Future<void> saveNotes(int id, String? notes) =>
      _api.put('/workout-sessions/$id', data: {'notes': notes});

  Future<void> setWeight(int setId, double kg) =>
      _api.put('/workout-sets/$setId', data: {'weight_kg': kg});

  Future<void> delete(int id) => _api.delete('/workout-sessions/$id');
}