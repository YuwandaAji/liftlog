import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../history/history_repository.dart';
import '../history/models/workout_calendar.dart';
import 'models/profile.dart';
import 'models/profile_overview.dart';
import 'profile_repository.dart';

DateTime _firstOfMonth(DateTime d) => DateTime(d.year, d.month);
DateTime _dayOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class ProfileProvider extends ChangeNotifier {
  ProfileProvider({required this.profiles, required this.history});

  final ProfileRepository profiles;
  final HistoryRepository history;

  bool loading = true;
  String? error;
  Profile? profile; // wajib
  ProfileOverview? overview; // opsional
  MonthCalendar? calendar; // bulan yang sedang tampil
  CalendarSummary? currentMonth; // ringkasan bulan berjalan (kartu atas)

  DateTime visibleMonth = _firstOfMonth(DateTime.now());
  DateTime selectedDay = _dayOnly(DateTime.now());

  CalendarDay? get selectedInfo => calendar?.dayOf(selectedDay);

  Future<void> load() async {
    error = null;
    if (profile == null) {
      loading = true;
      notifyListeners();
    }
    try {
      profile = await profiles.fetch();
    } catch (e) {
      error = e is ApiException ? e.message : 'Gagal memuat profil.';
    }
    try {
      overview = await profiles.overview();
    } catch (_) {}

    final nowMonth = _firstOfMonth(DateTime.now());
    await _loadMonth(visibleMonth);
    if (visibleMonth != nowMonth) {
      try {
        currentMonth = (await history.calendar(nowMonth)).summary;
      } catch (_) {}
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadMonth(DateTime month) async {
    try {
      final c = await history.calendar(month);
      calendar = c;
      if (month == _firstOfMonth(DateTime.now())) currentMonth = c.summary;
    } catch (_) {}
  }

  /// Dipanggil saat kalender digeser ke bulan lain.
  Future<void> changeMonth(DateTime focused) async {
    final m = _firstOfMonth(focused);
    if (m == visibleMonth) return;
    visibleMonth = m;
    final now = DateTime.now();
    selectedDay = m == _firstOfMonth(now) ? _dayOnly(now) : m;
    notifyListeners();
    await _loadMonth(m);
    notifyListeners();
  }

  Future<void> selectDay(DateTime d) async {
    selectedDay = _dayOnly(d);
    final m = _firstOfMonth(d);
    if (m != visibleMonth) {
      visibleMonth = m;
      notifyListeners();
      await _loadMonth(m);
    }
    notifyListeners();
  }

  /// Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> saveBody({
    required double weightKg,
    required double heightCm,
    required int age,
    required String gender,
    required String activityLevel,
  }) async {
    try {
      await profiles.updateBody(
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        gender: gender,
        activityLevel: activityLevel,
      );
      profile = await profiles.fetch();
      notifyListeners();
      return null;
    } catch (e) {
      return e is ApiException ? e.message : 'Gagal menyimpan perubahan.';
    }
  }
}