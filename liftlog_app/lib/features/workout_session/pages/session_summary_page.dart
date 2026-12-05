import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../pose/engine/form_score.dart';
import '../models/workout_session.dart';
import '../../workout_plans/widgets/progression_card.dart';
import '../../../core/navigation.dart';

String _clock(int s) {
  final m = s ~/ 60;
  final r = s % 60;
  return m == 0 ? '${r}s' : '${m}m ${r}s';
}

String _num(double v) =>
    v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1).replaceAll('.', ',');

class SessionSummaryPage extends StatelessWidget {
  const SessionSummaryPage({super.key, required this.session});

  final WorkoutSession session;

  @override
  Widget build(BuildContext context) {
    final s = session.summary;
    if (s == null) {
      return Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(backgroundColor: AppColors.black),
        body: Center(
          child: Text('Ringkasan tidak tersedia.',
              style: AppText.body(context, 14, color: AppColors.textSecondary)),
        ),
      );
    }

    final minutes = ((s.durationSeconds ?? 0) / 60).round();
    final plan = session.planName;
    final subtitle = plan == null
        ? 'Latihan bebas telah tercatat.'
        : '$plan${s.dayNumber != null ? ' · Hari ${s.dayNumber}' : ''} telah tercatat.';
    final score = s.formScore;
    final level = score == null ? null : formLevel(score);
    final planned = s.exercisesPlanned;

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('RINGKASAN SESI', style: AppText.head(context, 18)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration:
                            const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text('RINGKASAN LATIHAN · $minutes MENIT',
                          style: AppText.label(context, color: AppColors.lime)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('SESI SELESAI', style: AppText.head(context, 44)),
                  const SizedBox(height: 6),
                  Text(subtitle,
                      style: AppText.body(context, 13.5, color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                  IntrinsicHeight(
                    child:
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _StatCard(
                              label: 'REP VALID',
                              value: '${s.validReps}',
                              icon: Icons.check_circle_outline,
                              caption: s.targetPercent != null
                                  ? '${s.targetPercent}% Target Tercapai'
                                  : '${s.totalReps} rep total',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StatCard(
                              label: 'SKOR FORM',
                              value: score == null ? '–' : '${(score * 100).round()}%',
                              badge: level == null
                                  ? null
                                  : (level == FormLevel.valid ? 'VALID' : 'PERHATIAN'),
                              badgeGood: level == FormLevel.valid,
                            ),
                          ),
                        ],
                      ),
                  ),
                  for (final r in s.records.take(3)) ...[
                    const SizedBox(height: 12),
                    _RecordCard(record: r),
                  ],
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text('RINGKASAN GERAKAN', style: AppText.label(context)),
                      const Spacer(),
                      Text(
                        planned != null
                            ? '${s.exercisesComplete} DARI $planned LENGKAP'
                            : '${s.exercises.length} GERAKAN',
                        style: AppText.label(context, color: AppColors.lime),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final e in s.exercises) _ExerciseRow(summary: e),
                  ProgressionCard(
                    planId: session.workoutPlanId,
                    exerciseIds: s.exercises.map((e) => e.exerciseId).toSet(),
                    dayNumber: s.dayNumber,
                  ),
                                    const SizedBox(height: 14),
                  Text('TELEMETRI LATIHAN', style: AppText.label(context)),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                          child: _Tile(
                              label: 'DURASI',
                              value: s.durationSeconds == null ? '–' : _clock(s.durationSeconds!))),
                      const SizedBox(width: 8),
                      Expanded(child: _Tile(label: 'TOTAL SET', value: '${s.setsCount}')),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _Tile(
                              label: 'ISTIRAHAT',
                              value: s.avgRestSeconds == null ? '–' : _clock(s.avgRestSeconds!),
                              sub: 'rata-rata')),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_done_outlined, size: 16, color: AppColors.lime),
                      const SizedBox(width: 6),
                      Text('TERSIMPAN · SESI #${session.id}', style: AppText.label(context)),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                children: [
                  AppButton(label: 'SELESAI', onPressed: () => Navigator.of(context).pop()),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () {
                      tabRequest.value = 2; // tab Aktivitas
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    },
                    icon: const Icon(Icons.history),
                    label: const Text('LIHAT RIWAYAT'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: AppColors.border),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    this.icon,
    this.caption,
    this.badge,
    this.badgeGood = true,
  });

  final String label;
  final String value;
  final IconData? icon;
  final String? caption;
  final String? badge;
  final bool badgeGood;

  @override
  Widget build(BuildContext context) => Container(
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
                Expanded(child: Text(label, style: AppText.label(context))),
                if (icon != null) Icon(icon, size: 20, color: AppColors.lime),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: AppText.head(context, 54, color: AppColors.lime)),
            ),
            if (badge != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeGood ? AppColors.lime : AppColors.surfaceHigh,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(badge!,
                    style: AppText.label(context,
                        color: badgeGood ? Colors.black : AppColors.danger)),
              ),
            ],
            if (caption != null) ...[
              const SizedBox(height: 4),
              Text(caption!, style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
            ],
          ],
        ),
      );
}

class _RecordCard extends StatelessWidget {
  const _RecordCard({required this.record});
  final SessionRecord record;

  @override
  Widget build(BuildContext context) {
    final unit = record.isWeight ? 'kg' : 'rep';
    final now = record.isWeight
        ? 'kini ${_num(record.value)} kg'
        : 'kini ${_num(record.value)} rep dalam satu set';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lime.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.emoji_events_outlined, color: AppColors.lime, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.lime, borderRadius: BorderRadius.circular(6)),
                  child: Text('PR BARU', style: AppText.label(context, color: Colors.black)),
                ),
                const SizedBox(height: 6),
                Text('REKOR BARU — ${record.exerciseName.toUpperCase()}',
                    style: AppText.head(context, 18)),
                const SizedBox(height: 4),
                Text('+${_num(record.delta)} $unit dari rekor sebelumnya · $now',
                    style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  const _ExerciseRow({required this.summary});
  final ExerciseSummary summary;

  @override
  Widget build(BuildContext context) {
    final e = summary;
    final detail = e.isDuration
        ? '${e.setsCount} set · ${e.durationSeconds ?? 0} detik total'
        : '${e.setsCount} set · ${e.validReps} rep valid';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(e.isDuration ? Icons.timer_outlined : Icons.fitness_center,
                size: 20, color: AppColors.lime),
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
                    Text(e.name.toUpperCase(), style: AppText.head(context, 17)),
                    if (e.cameraPosition != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceHigh,
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(e.cameraPosition == 'front' ? 'DEPAN' : 'SAMPING',
                            style: AppText.label(context)),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(detail, style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          if (e.formScore != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${(e.formScore! * 100).round()}%',
                    style: AppText.head(context, 22, color: AppColors.lime)),
                Text('FORM', style: AppText.label(context)),
              ],
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, this.sub});
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: AppText.label(context)),
            const SizedBox(height: 6),
            Text(value, style: AppText.head(context, 22)),
            if (sub != null)
              Text(sub!, style: AppText.body(context, 11.5, color: AppColors.textSecondary)),
          ],
        ),
      );
}