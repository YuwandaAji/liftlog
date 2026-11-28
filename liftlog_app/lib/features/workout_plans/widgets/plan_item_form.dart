import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';

String _num(double v) => v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

/// Kartu dengan judul dan tombol − nilai +.
class PlanStepper extends StatelessWidget {
  const PlanStepper({
    super.key,
    required this.caption,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.step = 1,
    this.unit,
  });

  final String caption;
  final String title;
  final double value;
  final double min;
  final double max;
  final double step;
  final String? unit;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: onTap == null ? AppColors.textSecondary : Colors.white),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(caption, style: AppText.label(context)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(title, style: AppText.head(context, 20))),
              btn(Icons.remove, value - step >= min ? () => onChanged(value - step) : null),
              SizedBox(
                width: unit == null ? 54 : 78,
                child: Center(
                  child: Text('${_num(value)}${unit == null ? '' : ' $unit'}',
                      style: AppText.head(context, 22)),
                ),
              ),
              btn(Icons.add, value + step <= max ? () => onChanged(value + step) : null),
            ],
          ),
        ],
      ),
    );
  }
}

const kRestOptions = [30, 60, 90, 120, 180];

class RestSlider extends StatelessWidget {
  const RestSlider({
    super.key,
    required this.seconds,
    required this.onChanged,
    this.caption = 'PEMULIHAN',
    this.title = 'ISTIRAHAT ANTAR SET',
  });

  final int seconds;
  final ValueChanged<int> onChanged;
  final String caption;
  final String title;

  int get _index {
    var best = 0;
    var diff = 1 << 30;
    for (var i = 0; i < kRestOptions.length; i++) {
      final d = (kRestOptions[i] - seconds).abs();
      if (d < diff) {
        diff = d;
        best = i;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('PEMULIHAN', style: AppText.label(context)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: Text('ISTIRAHAT ANTAR SET', style: AppText.head(context, 20))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('$seconds DETIK',
                      style: AppText.label(context, color: AppColors.lime)),
                ),
              ],
            ),
            Slider(
              value: _index.toDouble(),
              min: 0,
              max: (kRestOptions.length - 1).toDouble(),
              divisions: kRestOptions.length - 1,
              activeColor: AppColors.lime,
              onChanged: (v) => onChanged(kRestOptions[v.round()]),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final o in kRestOptions)
                  Text('$o dtk', style: AppText.body(context, 11, color: AppColors.textSecondary)),
              ],
            ),
          ],
        ),
      );
}