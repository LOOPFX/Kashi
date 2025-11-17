import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class VoiceService {
  static final VoiceService _instance = VoiceService._internal();
  factory VoiceService() => _instance;
  VoiceService._internal();

  final FlutterTts _tts = FlutterTts();
  final stt.SpeechToText _speech = stt.SpeechToText();
  
  bool _isInitialized = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  
  double _speechRate = 1.0;
  double _volume = 1.0;
  String _language = 'en-US';

  bool get isInitialized => _isInitialized;
  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;

  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize TTS
      await _tts.setLanguage(_language);
      await _tts.setSpeechRate(_speechRate);
      await _tts.setVolume(_volume);
      await _tts.setPitch(1.0);

      _tts.setStartHandler(() {
        _isSpeaking = true;
      });

      _tts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _tts.setErrorHandler((msg) {
        _isSpeaking = false;
        print('TTS Error: $msg');
      });

      // Initialize STT
      _isInitialized = await _speech.initialize(
        onError: (error) => print('STT Error: $error'),
        onStatus: (status) => print('STT Status: $status'),
      );
    } catch (e) {
      print('Voice Service initialization error: $e');
      _isInitialized = false;
    }
  }

  Future<void> speak(String text, {bool queue = false}) async {
    if (!_isInitialized) await initialize();
    
    try {
      if (!queue) {
        await stop();
      }
      await _tts.speak(text);
    } catch (e) {
      print('Speak error: $e');
    }
  }

  Future<void> stop() async {
    await _tts.stop();
    _isSpeaking = false;
  }

  Future<String?> listen({
    Duration timeout = const Duration(seconds: 5),
    Function(String)? onResult,
  }) async {
    if (!_isInitialized) await initialize();
    
    if (!_speech.isAvailable) {
      return null;
    }

    String? finalResult;

    await _speech.listen(
      onResult: (result) {
        if (result.finalResult) {
          finalResult = result.recognizedWords;
          _isListening = false;
          if (onResult != null) {
            onResult(finalResult!);
          }
        }
      },
      listenFor: timeout,
      pauseFor: const Duration(seconds: 3),
      cancelOnError: true,
      partialResults: false,
      listenMode: stt.ListenMode.confirmation,
    );

    _isListening = true;

    // Wait for result or timeout
    await Future.delayed(timeout);
    
    if (_speech.isListening) {
      await _speech.stop();
    }
    
    _isListening = false;
    return finalResult;
  }

  Future<void> stopListening() async {
    await _speech.stop();
    _isListening = false;
  }

  Future<void> setSpeechRate(double rate) async {
    _speechRate = rate;
    await _tts.setSpeechRate(rate);
  }

  Future<void> setVolume(double volume) async {
    _volume = volume;
    await _tts.setVolume(volume);
  }

  Future<void> setLanguage(String language) async {
    _language = language;
    await _tts.setLanguage(language);
  }

  void dispose() {
    _tts.stop();
    _speech.stop();
  }
}
