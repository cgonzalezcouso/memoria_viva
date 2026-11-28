import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Lectura en voz alta (TTS) para enunciados y feedback.
class SpeechService {
  SpeechService();

  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> initialize() async {
    if (_ready || kIsWeb) {
      // En web también funciona, pero la inicialización puede fallar
      // en algunos navegadores; intentamos de todas formas.
    }

    try {
      await _tts.setLanguage('es-ES');
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    } catch (error, stackTrace) {
      debugPrint('SpeechService.initialize failed: $error\n$stackTrace');
    }
  }

  Future<void> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    if (!_ready) {
      await initialize();
    }

    try {
      await _tts.stop();
      await _tts.speak(trimmed);
    } catch (error, stackTrace) {
      debugPrint('SpeechService.speak failed: $error\n$stackTrace');
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  void dispose() {
    _tts.stop();
  }
}
