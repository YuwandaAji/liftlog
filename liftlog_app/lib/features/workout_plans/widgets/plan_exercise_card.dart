import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../models/plan_item.dart';

String _kg(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

class PlanExerciseCard extends StatelessWidget {
  const PlanExerciseCard({
    super.key,
    required this.index,
    required this.item,
    required this.onEdit,
    this.dragIndex,
    this.bottomGap = 10,
  });

  final int index; // 1-based
  final PlanItem item;
  final VoidCallback onEdit;

  /// Indeks di ReorderableListView; null = tanpa pegangan geser.
  final int? dragIndex;
  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final dumbbell = item.exerciseType == 'dumbbell';
    final w = item.weightKg;
    final detail = [
      item.targetLabel.replaceAll(' ', ''),
      'istirahat ${item.restSeconds} dtk',
      if (dumbbell && w != null && w > 0) '${_kg(w)} kg',
    ].join(' · ');

    return GestureDetector(
      onTap: onEdit,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomGap),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(index.toString().padLeft(2, '0'),
                  style: AppText.head(context, 17, color: AppColors.lime)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(item.exerciseName.toUpperCase(), style: AppText.head(context, 19)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(dumbbell ? 'DUMBBELL' : 'BEBAN TUBUH',
                            style: AppText.label(context, color: AppColors.lime)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(detail, style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
            if (dragIndex != null)
              ReorderableDragStartListener(
                index: dragIndex!,
                child: const Padding(
                  padding: EdgeInsets.only(left: 10, top: 6, bottom: 6),
                  child: Icon(Icons.drag_indicator, color: AppColors.textSecondary),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Baris di antara dua gerakan: istirahat sebelum gerakan berikutnya (ketuk untuk mengubah).
class PlanRestConnector extends StatelessWidget {
  const PlanRestConnector({super.key, required this.seconds, required this.onTap});

  final int seconds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 2),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Center(
                  child: Container(width: 2, height: 26, color: AppColors.border),
                ),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.timer_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 6),
              Expanded(
                child: Text('ISTIRAHAT ANTAR GERAKAN', style: AppText.label(context)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('$seconds DTK', style: AppText.label(context, color: AppColors.lime)),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}