import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../models/history_charts.dart';
import 'history_list.dart' show dayMonth, shortDate;

class ProgressCharts extends StatefulWidget {
  const ProgressCharts({super.key, required this.charts, required this.onOpenSession});

  final HistoryCharts? charts;

  /// Dipanggil saat panel sesi yang dipilih diketuk.
  final void Function(int sessionId) onOpenSession;

  @override
  State<ProgressCharts> createState() => _ProgressChartsState();
}

class _ProgressChartsState extends State<ProgressCharts> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final c = widget.charts;
    if (c == null || (c.trend.isEmpty && c.muscles.isEmpty)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text('Belum ada data 30 hari terakhir.',
              textAlign: TextAlign.center,
              style: AppText.body(context, 14, color: AppColors.textSecondary)),
        ),
      );
    }

    final points = c.trend.length > 12 ? c.trend.sublist(c.trend.length - 12) : c.trend;
    final shownValid = points.fold<int>(0, (a, p) => a + p.validReps);
    final shownTotal = points.fold<int>(0, (a, p) => a + p.totalReps);
    final shownAvg = shownTotal > 0 ? shownValid / shownTotal : null;
    final sel = (_selected != null && _selected! < points.length) ? _selected : null;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                      child: Text('TREN SKOR FORM (SESI TERAKHIR)',
                          style: AppText.label(context))),
                  if (shownAvg != null)
                    Text('${(shownAvg * 100).round()}% AVG',
                        style: AppText.head(context, 18, color: AppColors.lime)),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 120,
                child: points.isEmpty
                    ? Center(
                        child: Text('Belum ada data.',
                            style: AppText.body(context, 13, color: AppColors.textSecondary)))
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < points.length; i++)
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setState(() => _selected = sel == i ? null : i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 3),
                                  child: _Bar(point: points[i], selected: sel == i),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
              if (points.isNotEmpty) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(dayMonth(points.first.date), style: AppText.label(context)),
                    const Spacer(),
                    Text(dayMonth(points.last.date), style: AppText.label(context)),
                  ],
                ),
                const SizedBox(height: 12),
                if (sel != null)
                  _SelectedPanel(
                    point: points[sel],
                    onOpen: () => widget.onOpenSession(points[sel].sessionId),
                  )
                else
                  Text('Ketuk batang untuk melihat sesi',
                      style: AppText.body(context, 12, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
        if (c.muscles.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DISTRIBUSI BEBAN OTOT (SET, 30 HARI)', style: AppText.label(context)),
                const SizedBox(height: 14),
                for (final m in c.muscles) ...[
                  Row(
                    children: [
                      Expanded(
                          child: Text(m.label,
                              style: AppText.body(context, 13.5, weight: FontWeight.w600))),
                      Text('${m.percent}%',
                          style: AppText.body(context, 13,
                              color: AppColors.lime, weight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: m.percent / 100,
                      minHeight: 6,
                      color: AppColors.lime,
                      backgroundColor: AppColors.surfaceHigh,
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.point, required this.selected});

  final FormPoint point;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final good = point.formScore >= 0.8;
    final color = good ? AppColors.lime : AppColors.danger;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text('${(point.formScore * 100).round()}',
            style: AppText.label(context,
                color: selected ? Colors.white : AppColors.textSecondary)),
        const SizedBox(height: 4),
        Container(
          height: (88 * point.formScore).clamp(6.0, 88.0).toDouble(),
          decoration: BoxDecoration(
            color: color.withValues(alpha: selected ? 0.9 : 0.35),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
            border: Border(bottom: BorderSide(color: color, width: 3)),
          ),
        ),
      ],
    );
  }
}

class _SelectedPanel extends StatelessWidget {
  const _SelectedPanel({required this.point, required this.onOpen});

  final FormPoint point;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(shortDate(point.date),
                        style: AppText.label(context, color: AppColors.lime)),
                    const SizedBox(height: 4),
                    Text(point.title.toUpperCase(), style: AppText.head(context, 17)),
                    const SizedBox(height: 4),
                    Text(
                      '${point.validReps} rep valid · skor ${(point.formScore * 100).round()}%',
                      style: AppText.body(context, 12.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      );
}