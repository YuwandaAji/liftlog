import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import 'models/progression_suggestion.dart';
import 'workout_plan_repository.dart';

class ProgressionProvider extends ChangeNotifier {
  ProgressionProvider(this._repo, {required this.planId, required this.exerciseIds, this.dayNumber});

  final WorkoutPlanRepository _repo;
  final int planId;
  final int? dayNumber;

  /// Hanya gerakan yang dikerjakan di sesi ini yang ditampilkan.
  final Set<int> exerciseIds;

  bool loading = true;
  List<ProgressionSuggestion> items = [];

  /// plan_item_id yang sudah diterapkan di layar ini.
  final Set<int> applied = {};
  final Set<int> applying = {};

  String? error;

  Future<void> load() async {
    try {
      final all = await _repo.progression(planId);
      items = all.where((s) => exerciseIds.contains(s.exerciseId) && (dayNumber == null || s.dayNumber == null || s.dayNumber == dayNumber)).toList();
      error = null;
    } catch (e) {
      items = [];
      error = e is ApiException ? e.message : '$e';
    }
    loading = false;
    notifyListeners();
  }

  /// Menerapkan saran lewat PUT /plan-items/{id}, lalu memuat ulang data dari server.
  /// Mengembalikan pesan error, atau null bila berhasil.
  Future<String?> apply(ProgressionSuggestion s) async {
    final to = s.suggested;
    if (to == null || applying.contains(s.planItemId)) return null;

    applying.add(s.planItemId);
    notifyListeners();
    String? error;
    try {
      await _repo.updateItem(
        s.planItemId,
        weightKg: s.action == 'increase_weight' ? to.weightKg : null,
        targetReps: s.action == 'increase_reps' ? to.targetReps : null,
        targetSets: s.action == 'add_set' ? to.targetSets : null,
      );
      applied.add(s.planItemId);
      await load();
    } catch (e) {
      error = e is ApiException ? e.message : 'Gagal menerapkan saran.';
    }
    applying.remove(s.planItemId);
    notifyListeners();
    return error;
  }
}