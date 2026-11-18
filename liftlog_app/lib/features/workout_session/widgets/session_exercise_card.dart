import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../pose/engine/form_score.dart';
import '../models/session_step.dart';
import '../models/workout_set.dart';

class TypeBadge extends StatelessWidget {
  const TypeBadge(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(label, style: AppText.label(context, color: AppColors.lime)),
      );
}

/// Judul gerakan, subjudul, dan pil status per set.
class SessionExerciseCard extends StatelessWidget {
  const SessionExerciseCard({
    super.key,
    required this.index,
    required this.step,
    required this.sets,
    this.activeSet,
    this.subtitle,
    this.trailing,
  });

  final int index; // 1-based
  final SessionStep step;
  final List<WorkoutSet> sets; // set tersimpan untuk gerakan ini
  final int? activeSet; // 1-based; null = tidak ada yang disorot
  final String? subtitle;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('${index.toString().padLeft(2, '0')} ${step.name.toUpperCase()}',
                style: AppText.head(context, 32)),
            TypeBadge(step.typeBadge),
          ],
        ),
        if (subtitle != null || trailing != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              if (subtitle != null)
                Expanded(
                    child: Text(subtitle!,
                        style: AppText.body(context, 13.5, color: AppColors.textSecondary))),
              if (trailing != null)
                Text(trailing!, style: AppText.label(context, color: AppColors.lime)),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            for (var n = 1; n <= step.targetSets; n++) ...[
              Expanded(child: _Pill(n: n, step: step, sets: sets, active: n == activeSet)),
              if (n < step.targetSets) const SizedBox(width: 8),
            ],
          ],
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.n, required this.step, required this.sets, required this.active});

  final int n;
  final SessionStep step;
  final List<WorkoutSet> sets;
  final bool active;

  @override
  Widget build(BuildContext context) {
    WorkoutSet? done;
    for (final s in sets) {
      if (s.setNumber == n) done = s;
    }
    final sub = done != null
        ? (step.isDuration ? '${done.durationSeconds ?? 0}s' : '${done.validReps} Rep')
        : (active ? 'SEKARANG' : 'NANTI');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? AppColors.lime : Colors.transparent, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (done != null) ...[
                const Icon(Icons.check, size: 14, color: AppColors.lime),
                const SizedBox(width: 4),
              ],
              Text('SET $n',
                  style: AppText.body(context, 12, weight: FontWeight.w800,
                      color: done != null || active ? Colors.white : AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 2),
          Text(sub,
              style: AppText.body(context, 11.5,
                  color: done != null ? AppColors.lime : AppColors.textSecondary,
                  weight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Ringkasan set yang baru selesai.
class SetResultCard extends StatelessWidget {
  const SetResultCard({super.key, required this.result, required this.step});

  final WorkoutSet result;
  final SessionStep step;

  @override
  Widget build(BuildContext context) {
    final score = result.formScore;
    final good = score != null && formLevel(score) == FormLevel.valid;
    final stat = step.isDuration
        ? '${result.durationSeconds ?? 0} DETIK TERTAHAN'
        : '${result.validReps} REP VALID · ${result.totalReps} TOTAL';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.lime, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('SET ${result.setNumber} SELESAI', style: AppText.head(context, 18)),
                    if (step.isReached(result))
                      Text('TARGET TERCAPAI',
                          style: AppText.label(context, color: AppColors.lime)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(stat, style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (!step.isDuration)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(score == null ? '–' : '${(score * 100).round()}%',
                    style: AppText.head(context, 26,
                        color: good ? AppColors.lime : const Color(0xFFD0D0D5))),
                Text('SKOR FORM', style: AppText.label(context)),
              ],
            ),
        ],
      ),
    );
  }
}