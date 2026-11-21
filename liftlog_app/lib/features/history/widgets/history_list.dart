import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../pose/engine/form_score.dart';
import '../models/history_list.dart';

const _days = ['SEN', 'SEL', 'RAB', 'KAM', 'JUM', 'SAB', 'MIN'];
const _months = [
  'JAN', 'FEB', 'MAR', 'APR', 'MEI', 'JUN', 'JUL', 'AGU', 'SEP', 'OKT', 'NOV', 'DES'
];

/// "SEN, 10 MEI"
String shortDate(DateTime d) => '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "10 MEI"
String dayMonth(DateTime d) => '${d.day} ${_months[d.month - 1]}';

class HistoryListView extends StatelessWidget {
  const HistoryListView({super.key, required this.sessions, required this.onOpen});

  final List<HistorySession> sessions;
  final void Function(HistorySession) onOpen;

  static DateTime _monday(DateTime d) =>
      DateTime(d.year, d.month, d.day).subtract(Duration(days: d.weekday - 1));

  String _label(DateTime start, DateTime thisWeek) {
    if (start == thisWeek) return 'MINGGU INI';
    if (start == thisWeek.subtract(const Duration(days: 7))) return 'MINGGU LALU';
    final end = start.add(const Duration(days: 6));
    return '${dayMonth(start)} – ${dayMonth(end)}';
  }

  @override
  Widget build(BuildContext context) {
    if (sessions.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Center(
          child: Text('Belum ada riwayat. Selesaikan sesi pertamamu.',
              textAlign: TextAlign.center,
              style: AppText.body(context, 14, color: AppColors.textSecondary)),
        ),
      );
    }

    final thisWeek = _monday(DateTime.now());
    final groups = <DateTime, List<HistorySession>>{};
    for (final s in sessions) {
      groups.putIfAbsent(_monday(s.startedAt), () => []).add(s);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in groups.entries) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10, top: 4),
            child: Row(
              children: [
                Text(_label(e.key, thisWeek), style: AppText.label(context)),
                const Spacer(),
                Text('${e.value.length} SESI',
                    style: AppText.label(context, color: Colors.white)),
              ],
            ),
          ),
          for (final s in e.value) _SessionCard(session: s, onTap: () => onOpen(s)),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({required this.session, required this.onTap});

  final HistorySession session;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = session;
    final score = s.formScore;
    final good = score != null && formLevel(score) == FormLevel.valid;
    final pct = score == null ? '–' : '${(score * 100).round()}';
    final names = s.exerciseNames;
    final moves = names.isEmpty
        ? '${s.setsCount} set'
        : (names.length <= 3
            ? '${names.length} Gerakan (${names.join(', ')})'
            : '${names.length} Gerakan');

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(shortDate(s.startedAt),
                      style: AppText.label(context, color: AppColors.lime)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(s.title.toUpperCase(), style: AppText.head(context, 20)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$pct% FORM',
                      style: AppText.label(context,
                          color: good ? AppColors.lime : AppColors.danger)),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
            const SizedBox(height: 10),
            Text('${s.validReps} rep valid · Skor $pct%',
                style: AppText.body(context, 13.5, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.fitness_center, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text('$moves · ${s.minutes} Menit',
                      style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}