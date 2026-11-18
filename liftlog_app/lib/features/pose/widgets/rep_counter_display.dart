import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../workout_session/widgets/rest_timer.dart' show formatClock;

class RepCounterDisplay extends StatelessWidget {
  const RepCounterDisplay({
    super.key,
    required this.valid,
    required this.total,
    this.isDuration = false,
    this.held = Duration.zero,
  });

  final int valid;
  final int total;
  final bool isDuration;
  final Duration held;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(isDuration ? formatClock(held) : '$valid',
            style: AppText.head(context, 64, color: AppColors.lime)),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isDuration ? 'DURASI TERTAHAN' : 'REP VALID',
                style: AppText.label(context, color: Colors.white)),
            if (!isDuration && total > valid)
              Text('dari $total rep', style: AppText.body(context, 11.5, color: AppColors.textSecondary)),
          ],
        ),
      ],
    );
  }
}