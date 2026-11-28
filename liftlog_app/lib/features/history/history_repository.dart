import '../../core/api_client.dart';
import 'models/personal_record.dart';
import 'models/weekly_stats.dart';
import 'models/workout_calendar.dart';

class HistoryRepository {
  HistoryRepository(this._api);
  final ApiClient _api;

  Future<WeeklyStats> weeklyStats() async {
    final res = await _api.get('/stats/weekly');
    return WeeklyStats.fromJson(Map<String, dynamic>.from(res as Map));
  }

  /// Daftar rekor diurutkan terbaru lebih dulu; yang dikembalikan hanya yang pertama.
  Future<PersonalRecord?> latestRecord() async {
    final res = await _api.get('/personal-records');
    final list = res as List;
    if (list.isEmpty) return null;
    return PersonalRecord.fromJson(Map<String, dynamic>.from(list.first as Map));
  }

  /// Kalender satu bulan (month = tanggal mana pun di bulan itu).
  Future<MonthCalendar> calendar(DateTime month) async {
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final res = await _api.get('/workout-sessions/calendar', query: {'month': key});
    return MonthCalendar.fromJson(Map<String, dynamic>.from(res as Map));
  }
}