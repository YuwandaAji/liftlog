import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/api_client.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../exercises/models/exercise.dart';
import '../../pose/pages/camera_guide_page.dart';
import '../../pose/pages/live_camera_page.dart';
import '../../workout_plans/models/workout_plan.dart';
import '../models/session_step.dart';
import '../models/set_result.dart';
import '../rest_timer_provider.dart';
import '../widgets/example_video.dart';
import '../widgets/next_exercise_list.dart';
import '../widgets/rest_timer.dart';
import '../widgets/session_exercise_card.dart';
import '../workout_session_provider.dart';
import '../workout_session_repository.dart';
import '../voice_coach.dart';

class WorkoutSessionPage extends StatefulWidget {
  const WorkoutSessionPage._({required this.steps, this.planId, this.dayNumber, this.planName});

  final List<SessionStep> steps;
  final int? planId;
  final int? dayNumber;
  final String? planName;

  /// Latihan terjadwal (dari Beranda).
  static Future<bool?> openToday(BuildContext context, TodayWorkout today) {
    final steps =
        today.items.where((i) => i.exercise != null).map(SessionStep.fromPlanItem).toList();
    if (steps.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Rencana hari ini belum punya gerakan.')));
      return Future.value(null);
    }
    return Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => WorkoutSessionPage._(
        steps: steps,
        planId: today.plan?.id,
        dayNumber: today.dayNumber,
        planName: today.plan?.name,
      ),
    ));
  }

  /// Latihan bebas: satu gerakan, tanpa rencana (workout_plan_id kosong).
  static Future<bool?> openFree(BuildContext context, Exercise exercise) =>
      Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => WorkoutSessionPage._(steps: [SessionStep.free(exercise)]),
      ));

  @override
  State<WorkoutSessionPage> createState() => _WorkoutSessionPageState();
}

class _WorkoutSessionPageState extends State<WorkoutSessionPage> {
  late final WorkoutSessionProvider _session;
  final RestTimerProvider _rest = RestTimerProvider();
  Timer? _clock;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _session = WorkoutSessionProvider(
      WorkoutSessionRepository(context.read<ApiClient>()),
      steps: widget.steps,
      planId: widget.planId,
      dayNumber: widget.dayNumber,
      planName: widget.planName,
    );
    _session.start();
    _rest.onFinished = VoiceCoach.instance.restEnd;
    VoiceCoach.instance.warmUp();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _rest.dispose();
    _session.dispose();
    super.dispose();
  }

  // ---------- Aksi ----------

  Future<void> _startSet() async {
    final step = _session.current;
    if (step == null || _busy) return;
    _busy = true;
    try {
      if (!_session.guideSeen.contains(step.exercise.id)) {
        final ok = await CameraGuidePage.open(context, step.exercise);
        if (ok != true || !mounted) return;
        _session.guideSeen.add(step.exercise.id);
      }
      _session.rememberRest(_rest.stop());

      final result = await Navigator.of(context).push<SetResult>(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => LiveCameraPage(step: step, setNumber: _session.currentSetNumber),
      ));
      if (result == null || !mounted) return;
      await _save(result);
    } finally {
      _busy = false;
    }
  }

  Future<void> _save(SetResult result) async {
    final stepBefore = _session.current;
    final ok = await _session.saveSet(result);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_session.error ?? 'Gagal menyimpan set.'),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(label: 'COBA LAGI', onPressed: () => _save(result)),
      ));
      return;
    }
    if (_session.allDone) {
      await _finish();
      return;
    }
    _rest.start(stepBefore?.restSeconds ?? 60);
    VoiceCoach.instance.restStart(stepBefore?.restSeconds ?? 60);
  }

  Future<void> _finish() async {
    final ok = await _session.finish();
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(_session.error ?? 'Gagal menutup sesi.'),
        duration: const Duration(seconds: 10),
        action: SnackBarAction(label: 'COBA LAGI', onPressed: _finish),
      ));
      return;
    }
    _rest.stop();
    VoiceCoach.instance.sessionDone();

    final s = _session.summary;
    final score = s?.formScore == null ? '–' : '${(s!.formScore! * 100).round()}%';
    final minutes = ((s?.durationSeconds ?? 0) / 60).round();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('SESI SELESAI', style: AppText.head(ctx, 24)),
        content: Text(
          s == null
              ? 'Sesi tersimpan.'
              : '${s.validReps} rep valid · skor form $score · $minutes menit',
          style: AppText.body(ctx, 14, color: AppColors.textSecondary),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _requestExit() async {
    if (_busy) return;
    if (_session.loading || _session.saved.isEmpty) {
      await _session.discardEmpty();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final end = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('AKHIRI SESI?', style: AppText.head(ctx, 22)),
        content: Text('Set yang sudah tersimpan tetap masuk ke riwayat.',
            style: AppText.body(ctx, 14, color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Lanjut latihan')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Akhiri')),
        ],
      ),
    );
    if (end == true) await _finish();
  }

  void _skipRest() => _session.rememberRest(_rest.stop());

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestExit();
      },
      child: Scaffold(
        backgroundColor: AppColors.black,
        appBar: AppBar(
          backgroundColor: AppColors.black,
          elevation: 0,
          leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: _requestExit),
          title: Text('SESI LATIHAN', style: AppText.head(context, 18)),
          actions: [
            ListenableBuilder(
              listenable: VoiceCoach.instance,
              builder: (_, __) => IconButton(
                icon: Icon(VoiceCoach.instance.enabled ? Icons.volume_up : Icons.volume_off),
                onPressed: VoiceCoach.instance.toggle,
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Listenable.merge([_session, _rest]),
            builder: (context, _) => _body(context),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_session.loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.lime));
    }
    if (_session.session == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_session.error ?? 'Sesi gagal dimulai.',
                  textAlign: TextAlign.center,
                  style: AppText.body(context, 14, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              AppButton(label: 'COBA LAGI', onPressed: () => _session.start()),
            ],
          ),
        ),
      );
    }

    final step = _session.current;
    if (step == null) {
      // semua set selesai, sesi sedang ditutup
      return const Center(child: CircularProgressIndicator(color: AppColors.lime));
    }

    final resting = _rest.isActive && _session.lastSet != null;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: resting ? _restChildren(context) : _readyChildren(context, step),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: AppButton(
            label: resting
                ? 'MULAI SET ${_session.currentSetNumber} SEKARANG'
                : 'MULAI SET DENGAN KAMERA',
            loading: _session.saving,
            onPressed: _startSet,
          ),
        ),
      ],
    );
  }

  Widget _topRow(BuildContext context) {
    final label = widget.planId == null
        ? 'LATIHAN BEBAS'
        : 'HARI ${widget.dayNumber ?? '-'} · ${(widget.planName ?? '').toUpperCase()}';
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              color: AppColors.surfaceHigh, borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(color: AppColors.lime, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Text('${formatClock(_session.elapsed)} AKTIF',
                  style: AppText.label(context, color: Colors.white)),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label,
              style: AppText.label(context), overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  List<Widget> _readyChildren(BuildContext context, SessionStep step) {
    final n = _session.currentSetNumber;
    final idx = _session.stepIndex;
    final last = _session.lastSet;
    final showLast = last != null && last.exerciseId == step.exercise.id;

    return [
      _topRow(context),
      const SizedBox(height: 16),
      SessionExerciseCard(
        index: idx + 1,
        step: step,
        sets: _session.setsFor(step),
        activeSet: n,
        subtitle: 'Set $n dari ${step.targetSets} • Target ${step.perSetLabel}',
      ),
      const SizedBox(height: 14),
      ExampleVideo(
        key: ValueKey(step.exercise.id),
        exercise: step.exercise,
        badge: 'KAMERA ${step.exercise.cameraLabel.toUpperCase()}',
      ),
      if (showLast) ...[
        const SizedBox(height: 12),
        SetResultCard(result: last, step: step),
      ],
      const SizedBox(height: 12),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: AppColors.lime, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Posisikan kamera setinggi pinggul pada jarak 2–3 meter dan pastikan seluruh badan masuk bingkai sebelum rep pertama.',
                style: AppText.body(context, 13, color: AppColors.textSecondary, height: 1.4),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      NextExerciseList(steps: _session.upcoming, startIndex: idx + 1),
    ];
  }

  List<Widget> _restChildren(BuildContext context) {
    final last = _session.lastSet!;
    final doneStep = _session.stepOf(last) ?? _session.current!;
    final doneIdx = _session.steps.indexOf(doneStep);
    final next = _session.current!;
    final nextIdx = _session.stepIndex;

    return [
      _topRow(context),
      const SizedBox(height: 16),
      SessionExerciseCard(
        index: doneIdx + 1,
        step: doneStep,
        sets: _session.setsFor(doneStep),
        trailing: 'TARGET: ${doneStep.targetSets} SET',
      ),
      const SizedBox(height: 12),
      SetResultCard(result: last, step: doneStep),
      const SizedBox(height: 22),
      RestTimer(timer: _rest, onAddTime: () => _rest.extend(15), onSkip: _skipRest),
      const SizedBox(height: 22),
      NextSetCard(
        title:
            'SET ${_session.currentSetNumber} DARI ${next.targetSets}: ${next.name.toUpperCase()}',
        subtitle: '${next.perSetLabel} · ${next.loadLabel}',
        isLast: _session.isLastSet,
      ),
      const SizedBox(height: 16),
      NextExerciseList(steps: _session.upcoming, startIndex: nextIdx + 1),
    ];
  }
}