import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text.dart';
import '../../../core/widgets/app_button.dart';
import '../../exercises/models/exercise.dart';
import '../../workout_session/widgets/example_video.dart';

class CameraGuidePage extends StatelessWidget {
  const CameraGuidePage({super.key, required this.exercise});

  final Exercise exercise;

  static Future<bool?> open(BuildContext context, Exercise exercise) =>
      Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => CameraGuidePage(exercise: exercise)));

  bool get _side => exercise.cameraPosition != 'front';

  String get _joint => switch (exercise.jointB.toLowerCase()) {
        final j when j.contains('knee') => 'lutut',
        final j when j.contains('elbow') => 'siku',
        final j when j.contains('shoulder') => 'bahu',
        final j when j.contains('hip') => 'pinggul',
        final j when j.contains('ankle') => 'pergelangan kaki',
        final j when j.contains('wrist') => 'pergelangan tangan',
        _ => 'utama',
      };

  @override
  Widget build(BuildContext context) {
    final range = exercise.isDuration ? 'posisi tubuh' : 'rentang gerak repetisi';
    final items = <(String, String)>[
      (
        _side ? 'Kamera di samping tubuh' : 'Kamera di depan tubuh',
        _side
            ? 'Sudut tegak lurus 90° agar sendi $_joint terlihat jelas dan perhitungan sudut tepat.'
            : 'Berdiri menghadap kamera agar sendi $_joint dan kedua sisi tubuh terlihat jelas.'
      ),
      (
        'Jarak 2–3 meter',
        'Pastikan ${exercise.isDumbbell ? 'lintasan dumbbell dan ' : ''}seluruh $range tidak terpotong dari bingkai lensa.'
      ),
      (
        'Cahaya cukup, hindari backlight',
        'Hindari membelakangi jendela terbuka atau lampu sorot langsung agar kontur persendian tetap terlihat.'
      ),
      (
        'Badan terlihat penuh, kepala sampai kaki',
        'Titik tubuh dilacak dari telapak kaki sampai kepala, jadi seluruh badan harus masuk bingkai.'
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.black,
      appBar: AppBar(
        backgroundColor: AppColors.black,
        elevation: 0,
        title: Text('PANDUAN KAMERA ${exercise.name.toUpperCase()}',
            style: AppText.head(context, 16), overflow: TextOverflow.ellipsis),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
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
                      Flexible(
                        child: Text('PANDUAN SETUP KAMERA · ${exercise.name.toUpperCase()}',
                            style: AppText.label(context, color: AppColors.lime),
                            overflow: TextOverflow.ellipsis),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('POSISI KAMERA', style: AppText.head(context, 40)),
                  const SizedBox(height: 14),
                  Container(
                    height: 170,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _DiagramPainter(AppColors.lime)),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(8)),
                            child: Text(_side ? 'BIDANG SAGITAL' : 'BIDANG FRONTAL',
                                style: AppText.label(context, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Stat(label: 'SUDUT', value: _side ? '90°' : '0°', sub: _side ? 'Samping' : 'Depan'),
                      const SizedBox(width: 8),
                      const _Stat(label: 'JARAK IDEAL', value: '2–3 M', sub: 'Rentang penuh'),
                      const SizedBox(width: 8),
                      const _Stat(label: 'TINGGI', value: 'PINGGUL', sub: 'Sejajar sendi'),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text('CHECKLIST VERIFIKASI', style: AppText.label(context)),
                  const SizedBox(height: 10),
                  for (final it in items)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle, color: AppColors.lime, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(it.$1, style: AppText.head(context, 17)),
                                const SizedBox(height: 4),
                                Text(it.$2,
                                    style: AppText.body(context, 12.5,
                                        color: AppColors.textSecondary, height: 1.4)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 4),
                  OutlinedButton.icon(
                    onPressed: () => showExampleSheet(context, exercise),
                    icon: const Icon(Icons.play_circle_outline, color: AppColors.lime),
                    label: const Text('LIHAT CONTOH GERAKAN'),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Column(
                children: [
                  AppButton(label: 'MULAI REKAM', onPressed: () => Navigator.of(context).pop(true)),
                  const SizedBox(height: 8),
                  Text('PEMROSESAN POSE BERJALAN DI PERANGKAT', style: AppText.label(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.sub});
  final String label;
  final String value;
  final String sub;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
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
              Text(value, style: AppText.head(context, 22, color: AppColors.lime)),
              const SizedBox(height: 2),
              Text(sub, style: AppText.body(context, 11.5, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
}

/// Ilustrasi: HP di tripod (kiri), kerucut pandang, jarak, dan figur tubuh (kanan).
class _DiagramPainter extends CustomPainter {
  _DiagramPainter(this.accent);
  final Color accent;

  @override
  void paint(Canvas canvas, Size s) {
    final phone = Offset(s.width * 0.14, s.height * 0.55);
    final figX = s.width * 0.74;

    canvas.drawPath(
      Path()
        ..moveTo(phone.dx, phone.dy)
        ..lineTo(s.width * 0.96, s.height * 0.10)
        ..lineTo(s.width * 0.96, s.height * 0.90)
        ..close(),
      Paint()..color = accent.withValues(alpha: 0.10),
    );

    final gray = Paint()
      ..color = Colors.white54
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    // tripod
    canvas.drawLine(Offset(phone.dx, phone.dy + 10), Offset(phone.dx - 14, s.height * 0.86), gray);
    canvas.drawLine(Offset(phone.dx, phone.dy + 10), Offset(phone.dx + 14, s.height * 0.86), gray);
    canvas.drawLine(Offset(phone.dx, phone.dy + 10), Offset(phone.dx, s.height * 0.86), gray);
    // HP
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: phone, width: 14, height: 26), const Radius.circular(3)),
      Paint()..color = accent,
    );

    // figur
    final body = Paint()
      ..color = Colors.white
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final head = Offset(figX, s.height * 0.26);
    canvas.drawCircle(head, 9, body..style = PaintingStyle.stroke);
    canvas.drawLine(Offset(figX, s.height * 0.34), Offset(figX, s.height * 0.60), body);
    canvas.drawLine(Offset(figX, s.height * 0.40), Offset(figX - 16, s.height * 0.52), body);
    canvas.drawLine(Offset(figX, s.height * 0.40), Offset(figX + 16, s.height * 0.52), body);
    canvas.drawLine(Offset(figX, s.height * 0.60), Offset(figX - 11, s.height * 0.86), body);
    canvas.drawLine(Offset(figX, s.height * 0.60), Offset(figX + 11, s.height * 0.86), body);

    // garis jarak putus-putus
    final y = s.height * 0.93;
    final dash = Paint()
      ..color = accent
      ..strokeWidth = 2;
    for (var x = phone.dx; x < figX - 8; x += 12) {
      canvas.drawLine(Offset(x, y), Offset(x + 6, y), dash);
    }
    final tp = TextPainter(
      text: TextSpan(
        text: '2–3 METER',
        style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset((phone.dx + figX) / 2 - tp.width / 2, y - tp.height - 4));
  }

  @override
  bool shouldRepaint(covariant _DiagramPainter old) => false;
}