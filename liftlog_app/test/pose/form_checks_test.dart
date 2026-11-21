import 'package:flutter_test/flutter_test.dart';
import '../../lib/features/pose/engine/rep_counter_engine.dart';

void main() {
  const line = FormCheck(
      id: 'body_line', min: 155, max: 180, cue: 'Luruskan pinggul', minFrames: 3);

  RepCounterEngine engine() => RepCounterEngine(const EngineConfig(
        mode: CounterMode.zone,
        lowerAngle: 90,
        upperAngle: 160,
        smoothingAlpha: 1,
        checks: [line],
      ));

  // satu siklus push-up: tangan lurus, turun, naik lagi
  const elbow = [170.0, 120.0, 100.0, 80.0, 100.0, 120.0, 170.0];

  RepEvent rep(RepCounterEngine e, List<double> body) {
    var last = RepEvent.none;
    for (var i = 0; i < elbow.length; i++) {
      final ev = e.update(elbow[i], checkAngles: {'body_line': body[i]});
      if (ev != RepEvent.none) last = ev;
    }
    return last;
  }

  test('badan lurus: rep valid', () {
    final e = engine();
    expect(rep(e, List.filled(7, 175.0)), RepEvent.valid);
    expect(e.validReps, 1);
    expect(e.lastFaultCue, isNull);
  });

  test('pinggul turun sepanjang rep: kurang, bukan valid', () {
    final e = engine();
    expect(rep(e, List.filled(7, 140.0)), RepEvent.partial);
    expect(e.validReps, 0);
    expect(e.totalReps, 1);
    expect(e.lastFaultCue, 'Luruskan pinggul');
  });

  test('pelanggaran singkat (di bawah minFrames) diabaikan', () {
    final e = engine();
    expect(rep(e, [175, 175, 140, 140, 175, 175, 175]), RepEvent.valid);
    expect(e.lastFaultCue, isNull);
  });

  test('pelanggaran tidak terbawa ke rep berikutnya', () {
    final e = engine();
    rep(e, List.filled(7, 140.0));
    expect(rep(e, List.filled(7, 175.0)), RepEvent.valid);
    expect(e.validReps, 1);
    expect(e.totalReps, 2);
  });

  test('tanpa checkAngles perilaku lama tetap', () {
    final e = engine();
    for (final a in elbow) {
      e.update(a);
    }
    expect(e.validReps, 1);
  });
}