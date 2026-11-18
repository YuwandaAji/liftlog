import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';

class FormScoreDisplay extends StatelessWidget {
  const FormScoreDisplay({super.key, required this.score, this.width = 150});

  final double? score; // 0..1
  final double width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('SKOR FORM', style: AppText.label(context, color: Colors.white)),
              const Spacer(),
              Text(score == null ? '–' : '${(score! * 100).round()}%',
                  style: AppText.body(context, 13, weight: FontWeight.w800, color: AppColors.lime)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score ?? 0,
              minHeight: 5,
              color: AppColors.lime,
              backgroundColor: AppColors.surfaceHigh,
            ),
          ),
        ],
      ),
    );
  }
}