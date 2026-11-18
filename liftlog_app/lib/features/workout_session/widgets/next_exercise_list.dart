import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../models/session_step.dart';
import 'session_exercise_card.dart';

class NextExerciseList extends StatelessWidget {
  const NextExerciseList({super.key, required this.steps, required this.startIndex});

  final List<SessionStep> steps;
  final int startIndex; // indeks 0-based gerakan pertama di daftar ini

  @override
  Widget build(BuildContext context) {
    if (steps.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('BERIKUTNYA', style: AppText.label(context)),
            const Spacer(),
            Text('${steps.length} GERAKAN TERSISA',
                style: AppText.label(context, color: AppColors.lime)),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < steps.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text((startIndex + i + 1).toString().padLeft(2, '0'),
                    style: AppText.head(context, 22, color: AppColors.textSecondary)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(steps[i].name.toUpperCase(), style: AppText.head(context, 17)),
                          TypeBadge(steps[i].typeBadge),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(steps[i].detailLabel,
                          style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Kartu "set berikutnya" di mode istirahat.
class NextSetCard extends StatelessWidget {
  const NextSetCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.isLast = false,
  });

  final String title;
  final String subtitle;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SET BERIKUTNYA', style: AppText.label(context)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.lime.withValues(alpha: 0.5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(title, style: AppText.head(context, 17)),
                        if (isLast) const TypeBadge('TERAKHIR'),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                  ],
                ),
              ),
              const Icon(Icons.play_circle_fill, color: AppColors.lime, size: 32),
            ],
          ),
        ),
      ],
    );
  }
}