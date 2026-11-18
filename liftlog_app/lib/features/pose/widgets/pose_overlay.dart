import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../services/pose_detector_service.dart';

class PoseOverlay extends StatelessWidget {
  const PoseOverlay({super.key, required this.reading, this.mirror = false});

  final JointReading reading;

  /// true untuk kamera depan (preview tampil seperti cermin).
  final bool mirror;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(painter: _PosePainter(reading, mirror), size: Size.infinite),
      );
}

class _PosePainter extends CustomPainter {
  _PosePainter(this.reading, this.mirror);
  final JointReading reading;
  final bool mirror;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = reading.points
        .map((p) => Offset((mirror ? 1 - p.dx : p.dx) * size.width, p.dy * size.height))
        .toList();

    final line = Paint()
      ..color = AppColors.lime
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(pts[0], pts[1], line);
    canvas.drawLine(pts[1], pts[2], line);

    for (final p in pts) {
      canvas.drawCircle(p, 8, Paint()..color = Colors.white);
      canvas.drawCircle(p, 5, Paint()..color = AppColors.lime);
    }

    final tp = TextPainter(
      text: TextSpan(
        text: '${reading.angle.round()}°',
        style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w800, fontSize: 13),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(pts[1].dx + 14, pts[1].dy - tp.height / 2 - 4, tp.width + 12, tp.height + 8),
      const Radius.circular(6),
    );
    canvas.drawRRect(box, Paint()..color = AppColors.lime);
    tp.paint(canvas, Offset(box.left + 6, box.top + 4));
  }

  @override
  bool shouldRepaint(covariant _PosePainter old) =>
      old.reading != reading || old.mirror != mirror;
}