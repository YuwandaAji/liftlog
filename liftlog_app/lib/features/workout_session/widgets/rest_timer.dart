import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../rest_timer_provider.dart';

String formatClock(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:$m:$s' : '$m:$s';
}

class RestTimer extends StatelessWidget {
  const RestTimer({super.key, required this.timer, required this.onAddTime, required this.onSkip});

  final RestTimerProvider timer;
  final VoidCallback onAddTime;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final secs = (timer.remaining.inMilliseconds / 1000).ceil();
    final text = formatClock(Duration(seconds: secs));
    final ghost = OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(52),
      foregroundColor: Colors.white,
      side: const BorderSide(color: AppColors.border),
      shape: const StadiumBorder(),
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text('PEMULIHAN AKTIF', style: AppText.label(context, color: AppColors.lime)),
          ],
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: timer.fractionLeft,
                  strokeWidth: 10,
                  strokeCap: StrokeCap.round,
                  color: AppColors.lime,
                  backgroundColor: AppColors.surfaceHigh,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text, style: AppText.head(context, 64, color: AppColors.lime)),
                  const SizedBox(height: 4),
                  Text('TARGET JEDA ${timer.targetSeconds} DTK', style: AppText.label(context)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
                child: OutlinedButton(
                    style: ghost, onPressed: onAddTime, child: const Text('+15 DETIK'))),
            const SizedBox(width: 12),
            Expanded(
                child: OutlinedButton(style: ghost, onPressed: onSkip, child: const Text('LEWATI'))),
          ],
        ),
      ],
    );
  }
}