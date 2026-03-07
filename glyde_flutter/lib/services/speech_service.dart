import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Service wrapping speech recognition (STT) and text-to-speech (TTS).
class SpeechService {
  SpeechService._();

  static final SpeechService _instance = SpeechService._();
  static SpeechService get instance => _instance;

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  bool _isAvailable = false;
  bool get isAvailable => _isAvailable;

  bool _isListening = false;
  bool get isListening => _isListening;

  /// Initialize speech recognition. Call before first use.
  Future<bool> initialize() async {
    if (_isAvailable) return true;
    _isAvailable = await _speech.initialize(
      onError: (e) => debugPrint('Speech error: $e'),
      onStatus: (s) => debugPrint('Speech status: $s'),
    );
    return _isAvailable;
  }

  /// Initialize TTS.
  Future<void> initTts() async {
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.5);
  }

  String _transcriptBuffer = '';

  /// Start listening. Callback receives transcript updates (partial + final).
  Future<bool> startListening({
    required void Function(String transcript) onResult,
  }) async {
    if (!_isAvailable) {
      final ok = await initialize();
      if (!ok) return false;
    }

    if (_speech.isListening) return true;
    _isListening = true;
    _transcriptBuffer = '';

    final started = await _speech.listen(
      onResult: (result) {
        if (result.recognizedWords.isNotEmpty) {
          _transcriptBuffer = result.recognizedWords.trim();
          onResult(_transcriptBuffer);
        }
      },
      localeId: 'en_US',
      listenFor: const Duration(seconds: 60),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: ListenMode.dictation,
      ),
    );

    if (started != true) {
      _isListening = false;
      return false;
    }
    return true;
  }

  /// Stop listening. Returns final transcript.
  Future<String> stopListening() async {
    if (!_speech.isListening) return _transcriptBuffer;
    _isListening = false;
    final words = _speech.lastRecognizedWords;
    await _speech.stop();
    return words.trim().isNotEmpty ? words.trim() : _transcriptBuffer;
  }

  /// Speak text via TTS.
  Future<void> speak(String text) async {
    await _tts.speak(text);
  }

  /// Stop TTS.
  Future<void> stopSpeaking() async {
    await _tts.stop();
  }
}
