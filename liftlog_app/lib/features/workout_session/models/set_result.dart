import '../../pose/engine/form_score.dart';

/// Hasil satu set dari Kamera live (belum disimpan ke server).
class SetResult {
  const SetResult({required this.validReps, required this.totalReps, this.durationSeconds});

  final int validReps;
  final int totalReps;
  final int? durationSeconds; // khusus gerakan durasi (plank)

  double? get formScore => computeFormScore(validReps, totalReps);
}