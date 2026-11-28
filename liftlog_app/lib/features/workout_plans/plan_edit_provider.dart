import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import '../exercises/models/exercise.dart';
import 'models/plan_detail.dart';
import 'models/plan_item.dart';
import 'workout_plan_repository.dart';

class PlanEditProvider extends ChangeNotifier {
  PlanEditProvider(this._repo);

  final WorkoutPlanRepository _repo;

  bool loading = true;
  bool busy = false; // sedang menyimpan perubahan
  String? error;
  PlanDetail? plan;
  int selectedDay = 1;
  List<Exercise>? _exercises;

  /// Urutan sementara saat menunggu server (hari -> daftar id).
  final Map<int, List<int>> _pendingOrder = {};

  String _msg(Object e, String fallback) => e is ApiException ? e.message : fallback;

  Future<void> load() async {
    error = null;
    if (plan == null) {
      loading = true;
      notifyListeners();
    }
    try {
      plan = await _repo.activePlan();
      if (plan != null && selectedDay > plan!.dayCount) selectedDay = 1;
    } catch (e) {
      error = _msg(e, 'Gagal memuat rencana.');
    }
    loading = false;
    notifyListeners();
  }

  void selectDay(int day) {
    selectedDay = day;
    notifyListeners();
  }

  /// Item satu hari, memakai urutan sementara bila sedang menyimpan urutan baru.
  List<PlanItem> itemsOfDay(int day) {
    final base = plan?.itemsOfDay(day) ?? const <PlanItem>[];
    final order = _pendingOrder[day];
    if (order == null || order.length != base.length) return base;
    final byId = {for (final i in base) i.id: i};
    if (order.any((id) => byId[id] == null)) return base;
    return [for (final id in order) byId[id]!];
  }

  Future<List<Exercise>> loadExercises() async => _exercises ??= await _repo.exercises();

  /// Menjalankan perubahan lalu memuat ulang. Mengembalikan pesan error atau null.
  Future<String?> _mutate(Future<void> Function() action, String fallback) async {
    busy = true;
    notifyListeners();
    try {
      await action();
      await load();
      busy = false;
      notifyListeners();
      return null;
    } catch (e) {
      busy = false;
      notifyListeners();
      return _msg(e, fallback);
    }
  }

  Future<String?> saveSchedule(List<int> weekdays) =>
      _mutate(() => _repo.setSchedule(plan!.id, weekdays), 'Gagal mengubah hari latihan.');

  Future<String?> addItem(int exerciseId) => _mutate(
      () => _repo.addItem(plan!.id, exerciseId: exerciseId, dayNumber: selectedDay),
      'Gagal menambah gerakan.');

  Future<String?> updateItem(
    int itemId, {
    int? targetSets,
    int? targetReps,
    int? targetDurationSeconds,
    double? weightKg,
    int? restSeconds,
    int? restAfterSeconds,
  }) =>
      _mutate(
        () => _repo.updateItem(
          itemId,
          targetSets: targetSets,
          targetReps: targetReps,
          targetDurationSeconds: targetDurationSeconds,
          weightKg: weightKg,
          restSeconds: restSeconds,
          restAfterSeconds: restAfterSeconds,
        ),
        'Gagal menyimpan perubahan.',
      );

  Future<String?> deleteItem(int itemId) =>
      _mutate(() => _repo.deleteItem(itemId), 'Gagal menghapus gerakan.');

  /// Dipanggil dari ReorderableListView.onReorder.
  Future<String?> reorderDay(int day, int oldIndex, int newIndex) async {
    final p = plan;
    if (p == null) return null;

    final items = itemsOfDay(day).toList();
    if (oldIndex < 0 || oldIndex >= items.length) return null;
    if (newIndex > oldIndex) newIndex -= 1;
    if (newIndex == oldIndex) return null;

    final moved = items.removeAt(oldIndex);
    items.insert(newIndex, moved);
    final ids = items.map((i) => i.id).toList();

    _pendingOrder[day] = ids;
    notifyListeners();

    String? err;
    try {
      await _repo.reorder(p.id, day, ids);
    } catch (e) {
      err = _msg(e, 'Gagal mengubah urutan.');
    }
    await load();
    _pendingOrder.remove(day);
    notifyListeners();
    return err;
  }
}