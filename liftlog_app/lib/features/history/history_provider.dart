import 'package:flutter/foundation.dart';
import '../../core/api_client.dart';
import 'models/history_charts.dart';
import 'models/history_list.dart';
import 'session_history_repository.dart';

class HistoryProvider extends ChangeNotifier {
  HistoryProvider(this._repo);

  final SessionHistoryRepository _repo;

  bool loading = true;
  String? error;
  HistoryList? list;
  HistoryCharts? charts; // opsional: gagal diam-diam

  Future<void> load() async {
    error = null;
    if (list == null) {
      loading = true;
      notifyListeners();
    }
    try {
      list = await _repo.list();
    } catch (e) {
      error = e is ApiException ? e.message : 'Gagal memuat riwayat.';
    }
    try {
      charts = await _repo.charts();
    } catch (_) {}
    loading = false;
    notifyListeners();
  }
}