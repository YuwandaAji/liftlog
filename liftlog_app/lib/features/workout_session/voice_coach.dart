import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Pelatih suara: text-to-speech di perangkat (offline). Singleton agar
/// status mute tetap sama di semua halaman selama aplikasi terbuka.
class VoiceCoach extends ChangeNotifier {
  VoiceCoach._();
  static final VoiceCoach instance = VoiceCoach._();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;
  bool enabled = true;

  Future<void> warmUp() async {
    if (_ready) return;
    _ready = true;
    try {
      // Bila suara Indonesia belum terpasang di HP, pakai bahasa bawaan mesin TTS.
      final id = await _tts.isLanguageAvailable('id-ID');
      if (id == true) await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.5);
      await _tts.setVolume(1.0);
    } catch (_) {}
  }

  Future<void> say(String text) async {
    if (!enabled) return;
    try {
      await warmUp();
      await _tts.stop(); // ucapan terbaru menggantikan yang masih berjalan
      await _tts.speak(text);
    } catch (_) {}
  }

  void toggle() {
    enabled = !enabled;
    if (!enabled) _tts.stop();
    notifyListeners();
  }

  void restStart(int seconds) => say('Bagus. Istirahat ${_dur(seconds)}.');
  void restEnd() => say('Waktu istirahat habis. Siap untuk set berikutnya.');
  void sessionDone() => say('Latihan selesai. Kerja bagus!');

  static String _dur(int s) => s >= 60 && s % 60 == 0 ? '${s ~/ 60} menit' : '$s detik';
}