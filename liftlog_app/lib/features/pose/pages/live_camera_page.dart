import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../workout_session/models/session_step.dart';
import '../../workout_session/models/set_result.dart';
import '../../workout_session/widgets/example_video.dart';
import '../engine/rep_counter_engine.dart';
import '../services/camera_service.dart';
import '../services/pose_detector_service.dart';
import '../widgets/form_score_display.dart';
import '../widgets/pose_overlay.dart';
import '../widgets/rep_counter_display.dart';
import '../../workout_session/voice_coach.dart';
import 'package:flutter/foundation.dart';

enum _CamStatus { starting, ready, denied, error }

class LiveCameraPage extends StatefulWidget {
  const LiveCameraPage({super.key, required this.step, required this.setNumber});

  final SessionStep step;
  final int setNumber;

  @override
  State<LiveCameraPage> createState() => _LiveCameraPageState();
}

class _LiveCameraPageState extends State<LiveCameraPage> {
  static const _minLikelihood = 0.5;

  final _camera = CameraService();
  final _detector = PoseDetectorService();
  late final RepCounterEngine _engine;
  late final JointTracker _tracker;

  _CamStatus _status = _CamStatus.starting;
  String? _errorText;
  bool _paused = false;
  bool _visible = false;
  JointReading? _reading;
  RepEvent? _flash;
  Timer? _flashTimer;
  int _lastHoldSpoken = 0;
  String _flashText = 'REP KURANG';
  String _debugChecks = '';

  static const _cueMinTarget = 8;

  void _speak(RepEvent event) {
    final voice = VoiceCoach.instance;

    if (_isDuration) {
      final s = _engine.heldDuration.inSeconds;
      if (s > 0 && s % 10 == 0 && s != _lastHoldSpoken) {
        _lastHoldSpoken = s;
        voice.say('$s detik');
      }
      return;
    }

    if (event == RepEvent.partial) {
      voice.say(_engine.lastFaultCue ?? 'Kurang');
      return;
    }
    if (event != RepEvent.valid) return;

    final n = _engine.validReps;
    final target = widget.step.targetReps ?? 0;
    final left = target - n;

    if (target <= 0 || left < 0) {
      voice.say('$n');
      return;
    }
    if (left == 0) {
      voice.say('$n. Target tercapai, simpan set.');
      return;
    }

     if (target >= _cueMinTarget) {
      if (n == (target / 2).round()) {
        voice.say('Bagus, tinggal setengah lagi.');
        return;
      }
      if (left >= 2 && left <= 4) {
        voice.say('$left lagi.');
        return;
      }
      if (left == 1) {
        voice.say('Satu lagi, semangat!');
        return;
      }
    }
    voice.say('$n');
  }

  bool get _isDuration => widget.step.isDuration;
  bool get _hasProgress =>
      _isDuration ? _engine.heldDuration.inSeconds > 0 : _engine.totalReps > 0;

  @override
  void initState() {
    super.initState();
    final ex = widget.step.exercise;
    _engine = RepCounterEngine(EngineConfig.fromExercise(
      name: ex.name,
      kind: ex.kind,
      lowerAngle: ex.lowerAngle.toDouble(),
      upperAngle: ex.upperAngle.toDouble(),
      checks: ex.formChecks
          .map((c) => FormCheck(
                id: c.id,
                min: c.min,
                max: c.max,
                cue: c.cue,
                minFrames: c.minFrames,
              ))
          .toList(),
    ));
    _tracker = JointTracker(jointA: ex.jointA, jointB: ex.jointB, jointC: ex.jointC);
    _init();
  }

  Future<void> _init() async {
    if (!_tracker.isValid) {
      setState(() {
        _status = _CamStatus.error;
        _errorText = 'Konfigurasi sendi gerakan ini tidak dikenali.';
      });
      return;
    }
    final perm = await Permission.camera.request();
    if (!mounted) return;
    if (!perm.isGranted) {
      setState(() => _status = _CamStatus.denied);
      return;
    }
    try {
      await _camera.open();
      if (!mounted) {
        await _camera.dispose();
        return;
      }
      await _camera.startStream(_onImage);
      setState(() => _status = _CamStatus.ready);
    } catch (e) {
      if (mounted) {
        setState(() {
          _status = _CamStatus.error;
          _errorText = '$e';
        });
      }
    }
  }

  Future<void> _onImage(CameraImage image) async {
    if (_paused || !mounted) return;
    final cam = _camera.description;
    if (cam == null) return;

    final frame = await _detector.process(image, cam, _camera.deviceOrientation);
    if (frame == null || !mounted || _paused) return;

    final reading = _tracker.read(frame);
    if (reading == null || reading.minLikelihood < _minLikelihood) {
      if (_visible || _reading != null) {
        setState(() {
          _visible = false;
          _reading = null;
        });
      }
      return;
    }

    final checkAngles = <String, double>{};
    for (final c in widget.step.exercise.formChecks) {
      final v = JointTracker.angleOf(frame, c.jointA, c.jointB, c.jointC);
      if (v != null) checkAngles[c.id] = v;
    }
    if (kDebugMode) {
      _debugChecks =
          checkAngles.entries.map((e) => '${e.key} ${e.value.round()}°').join('   ');
    }

    final event = _engine.update(reading.angle, checkAngles: checkAngles, at: DateTime.now());
    if (event == RepEvent.valid) HapticFeedback.lightImpact();
    if (event != RepEvent.none) _showFlash(event);
    _speak(event);
    setState(() {
      _reading = reading;
      _visible = true;
    });
  }

  void _showFlash(RepEvent event) {
    _flash = event;
    _flashText = event == RepEvent.valid
        ? 'REP VALID'
        : (_engine.lastFaultCue ?? 'REP KURANG').toUpperCase();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _flash = null);
    });
  }

  Future<void> _openExample() async {
    setState(() => _paused = true);
    await showExampleSheet(context, widget.step.exercise);
    if (mounted) setState(() => _paused = false);
  }

  void _save() {
    _paused = true;
    Navigator.of(context).pop(SetResult(
      validReps: _engine.validReps,
      totalReps: _engine.totalReps,
      durationSeconds: _isDuration ? _engine.heldDuration.inSeconds : null,
    ));
  }

  Future<void> _close() async {
    if (_hasProgress) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('BUANG SET INI?', style: AppText.head(ctx, 22)),
          content: Text('Rep yang sudah terhitung tidak akan disimpan.',
              style: AppText.body(ctx, 14, color: AppColors.textSecondary)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Lanjut')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Buang')),
          ],
        ),
      );
      if (ok != true) return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    _camera.dispose();
    _detector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              _header(context),
              Expanded(child: _preview(context)),
              _bottom(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(onPressed: _close, icon: const Icon(Icons.close)),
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
                      decoration: BoxDecoration(
                        color: _status == _CamStatus.ready ? AppColors.lime : AppColors.textSecondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(_status == _CamStatus.ready ? 'TRACKING AKTIF' : 'MENYIAPKAN KAMERA',
                        style: AppText.label(context, color: Colors.white)),
                  ],
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _openExample,
                icon: const Icon(Icons.play_circle_outline, size: 18),
                label: const Text('CONTOH'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Flexible(
                  child: Text(widget.step.name.toUpperCase(),
                      style: AppText.head(context, 30), overflow: TextOverflow.ellipsis),
                ),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('SET ${widget.setNumber} DARI ${widget.step.targetSets}',
                      style: AppText.label(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _preview(BuildContext context) {
    switch (_status) {
      case _CamStatus.starting:
        return const Center(child: CircularProgressIndicator(color: AppColors.lime));
      case _CamStatus.denied:
        return _Message(
          text: 'Izin kamera diperlukan untuk menghitung repetisi.',
          action: 'BUKA PENGATURAN',
          onAction: openAppSettings,
        );
      case _CamStatus.error:
        return _Message(
          text: _errorText ?? 'Kamera tidak dapat dibuka.',
          action: 'KEMBALI',
          onAction: () => Navigator.of(context).pop(),
        );
      case _CamStatus.ready:
        break;
    }

    final c = _camera.controller!;
    final ps = c.value.previewSize!;
    final ratio = ps.shortestSide / ps.longestSide; // portrait

    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(c),
            if (_reading != null) PoseOverlay(reading: _reading!, mirror: _camera.isFront),
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RepCounterDisplay(
                      valid: _engine.validReps,
                      total: _engine.totalReps,
                      isDuration: _isDuration,
                      held: _engine.heldDuration,
                    ),
                    if (!_isDuration) ...[
                      const SizedBox(height: 6),
                      FormScoreDisplay(score: _engine.formScore),
                    ],
                  ],
                ),
              ),
            ),
            if (_debugChecks.isNotEmpty)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(_debugChecks,
                      style: const TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
            if (_flash != null)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _flash == RepEvent.valid ? AppColors.lime : AppColors.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_flashText,
                      style: AppText.label(context, color: Colors.black)),
                ),
              ),
            if (_isDuration && _visible)
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: _engine.inRange ? AppColors.lime : AppColors.danger,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_engine.inRange ? 'POSISI BENAR' : 'LURUSKAN TUBUH',
                      style: AppText.label(context, color: Colors.black)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bottom(BuildContext context) {
    final hint = !_visible
        ? 'Badan belum terlihat penuh. Mundur sampai kepala sampai kaki masuk bingkai.'
        : _engine.isCalibrating
            ? 'Berbaring diam sebentar untuk kalibrasi.'
            : (widget.step.exercise.cameraPosition == 'front'
                ? 'Kamera di depan, badan terlihat penuh.'
                : 'Kamera di samping, badan terlihat penuh.');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(label: 'SIMPAN SET', onPressed: _hasProgress ? _save : null),
          const SizedBox(height: 8),
          Text(hint,
              textAlign: TextAlign.center,
              style: AppText.body(context, 12.5, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.action, required this.onAction});
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text,
                  textAlign: TextAlign.center,
                  style: AppText.body(context, 14, color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              AppButton(label: action, onPressed: onAction),
            ],
          ),
        ),
      );
}