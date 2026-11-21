import 'dart:math' as math;
import 'dart:ui' show Offset, Size;
import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import '../engine/angle_calculator.dart';

class PoseFrame {
  const PoseFrame({required this.size, required this.landmarks});

  /// Ukuran gambar setelah diputar sesuai orientasi (piksel).
  final Size size;
  final Map<PoseLandmarkType, PoseLandmark> landmarks;
}

class JointReading {
  const JointReading({required this.angle, required this.minLikelihood, required this.points});

  final double angle;
  final double minLikelihood;

  /// Titik a, b, c ternormalisasi 0..1 (untuk overlay).
  final List<Offset> points;
}

/// Membaca satu sudut dari tiga sendi generik (joint_a/b/c di tabel exercises).
class JointTracker {
  JointTracker({required String jointA, required String jointB, required String jointC})
      : _joints = [jointA, jointB, jointC].map(_pair).toList();

  final List<(PoseLandmarkType, PoseLandmarkType)?> _joints;

  bool get isValid => _joints.every((j) => j != null);

  static (PoseLandmarkType, PoseLandmarkType)? _pair(String joint) {
    final j = joint.toLowerCase();
    if (j.contains('shoulder')) {
      return (PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder);
    }
    if (j.contains('elbow')) return (PoseLandmarkType.leftElbow, PoseLandmarkType.rightElbow);
    if (j.contains('wrist')) return (PoseLandmarkType.leftWrist, PoseLandmarkType.rightWrist);
    if (j.contains('hip')) return (PoseLandmarkType.leftHip, PoseLandmarkType.rightHip);
    if (j.contains('knee')) return (PoseLandmarkType.leftKnee, PoseLandmarkType.rightKnee);
    if (j.contains('ankle')) return (PoseLandmarkType.leftAnkle, PoseLandmarkType.rightAnkle);
    return null;
  }

  List<PoseLandmark>? _collect(PoseFrame frame, {required bool left}) {
    final out = <PoseLandmark>[];
    for (final j in _joints) {
      final lm = frame.landmarks[left ? j!.$1 : j!.$2];
      if (lm == null) return null;
      out.add(lm);
    }
    return out;
  }

  Point2 _p2(PoseLandmark l) => Point2(l.x, l.y, l.likelihood);

  JointReading? read(PoseFrame frame) {
    if (!isValid || frame.landmarks.isEmpty) return null;
    final left = _collect(frame, left: true);
    final right = _collect(frame, left: false);
    if (left == null || right == null) return null;

    final useLeft = AngleCalculator.leftIsBetter(
      left.map(_p2).toList(),
      right.map(_p2).toList(),
    );
    final chosen = useLeft ? left : right;
    final p = chosen.map(_p2).toList();
    final angle = AngleCalculator.degrees(p[0], p[1], p[2]);
    if (angle.isNaN) return null;

    return JointReading(
      angle: angle,
      minLikelihood: chosen.map((l) => l.likelihood).reduce(math.min),
      points: chosen
          .map((l) => Offset(l.x / frame.size.width, l.y / frame.size.height))
          .toList(),
    );
  }

  /// Sudut dari tiga sendi generik (sisi kiri/kanan dipilih dari likelihood).
  /// Null bila sendi tidak dikenali atau tidak terbaca cukup jelas, sehingga
  /// pemeriksaan form dilewati dan tidak menghukum rep karena pose tidak terbaca.
  static double? angleOf(
    PoseFrame frame,
    String a,
    String b,
    String c, {
    double minLikelihood = 0.5,
  }) {
    final pairs = [a, b, c].map(_pair).toList();
    if (pairs.any((p) => p == null)) return null;

    List<PoseLandmark>? side(bool left) {
      final out = <PoseLandmark>[];
      for (final p in pairs) {
        final lm = frame.landmarks[left ? p!.$1 : p!.$2];
        if (lm == null) return null;
        out.add(lm);
      }
      return out;
    }

    final l = side(true);
    final r = side(false);
    if (l == null || r == null) return null;

    Point2 p2(PoseLandmark m) => Point2(m.x, m.y, m.likelihood);
    final useLeft = AngleCalculator.leftIsBetter(l.map(p2).toList(), r.map(p2).toList());
    final chosen = useLeft ? l : r;
    if (chosen.map((m) => m.likelihood).reduce(math.min) < minLikelihood) return null;

    final pts = chosen.map(p2).toList();
    final angle = AngleCalculator.degrees(pts[0], pts[1], pts[2]);
    return angle.isNaN ? null : angle;
  }
}

class PoseDetectorService {
  final PoseDetector _detector =
      PoseDetector(options: PoseDetectorOptions(mode: PoseDetectionMode.stream));
  bool _busy = false;

  static const _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };

  /// Null bila frame dilewati (masih memproses frame sebelumnya).
  /// PoseFrame dengan landmarks kosong berarti tidak ada orang terdeteksi.
  Future<PoseFrame?> process(
      CameraImage image, CameraDescription camera, DeviceOrientation orientation) async {
    if (_busy) return null;
    _busy = true;
    try {
      final input = _toInputImage(image, camera, orientation);
      if (input == null) return null;
      final poses = await _detector.processImage(input);

      final rotation = input.metadata!.rotation;
      final swap = rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final size = swap
          ? Size(image.height.toDouble(), image.width.toDouble())
          : Size(image.width.toDouble(), image.height.toDouble());

      return PoseFrame(size: size, landmarks: poses.isEmpty ? const {} : poses.first.landmarks);
    } finally {
      _busy = false;
    }
  }

  InputImage? _toInputImage(
      CameraImage image, CameraDescription camera, DeviceOrientation orientation) {
    final base = _orientations[orientation];
    if (base == null) return null;
    final sensor = camera.sensorOrientation;
    final compensation = camera.lensDirection == CameraLensDirection.front
        ? (sensor + base) % 360
        : (sensor - base + 360) % 360;
    final rotation = InputImageRotationValue.fromRawValue(compensation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null || format != InputImageFormat.nv21 || image.planes.length != 1) {
      return null;
    }

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> close() => _detector.close();
}