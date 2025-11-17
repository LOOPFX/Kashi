import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kashi_wallet/config/app_config.dart';
import 'package:kashi_wallet/services/voice_service.dart';

class AccessibilityProvider with ChangeNotifier {
  bool _isEnabled = true;
  bool _isHighContrast = true;
  bool _isLargeText = true;
  double _ttsSpeed = AppConfig.defaultTtsSpeed;
  double _ttsVolume = AppConfig.defaultTtsVolume;
  double _hapticIntensity = AppConfig.defaultHapticIntensity;
  
  final VoiceService _voiceService = VoiceService();

  // Getters
  bool get isEnabled => _isEnabled;
  bool get isHighContrast => _isHighContrast;
  bool get isLargeText => _isLargeText;
  double get ttsSpeed => _ttsSpeed;
  double get ttsVolume => _ttsVolume;
  double get hapticIntensity => _hapticIntensity;

  AccessibilityProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isEnabled = prefs.getBool('accessibility_enabled') ?? true;
      _isHighContrast = prefs.getBool('high_contrast') ?? true;
      _isLargeText = prefs.getBool('large_text') ?? true;
      _ttsSpeed = prefs.getDouble('tts_speed') ?? AppConfig.defaultTtsSpeed;
      _ttsVolume = prefs.getDouble('tts_volume') ?? AppConfig.defaultTtsVolume;
      _hapticIntensity = prefs.getDouble('haptic_intensity') ?? AppConfig.defaultHapticIntensity;
      
      // Apply voice settings
      await _voiceService.setSpeechRate(_ttsSpeed);
      await _voiceService.setVolume(_ttsVolume);
      
      notifyListeners();
    } catch (e) {
      print('Error loading accessibility settings: $e');
    }
  }

  Future<void> toggleAccessibility() async {
    _isEnabled = !_isEnabled;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> toggleHighContrast() async {
    _isHighContrast = !_isHighContrast;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> toggleLargeText() async {
    _isLargeText = !_isLargeText;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setTtsSpeed(double speed) async {
    _ttsSpeed = speed;
    await _voiceService.setSpeechRate(speed);
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setTtsVolume(double volume) async {
    _ttsVolume = volume;
    await _voiceService.setVolume(volume);
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setHapticIntensity(double intensity) async {
    _hapticIntensity = intensity;
    await _saveSettings();
    notifyListeners();
  }

  Future<void> _saveSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('accessibility_enabled', _isEnabled);
      await prefs.setBool('high_contrast', _isHighContrast);
      await prefs.setBool('large_text', _isLargeText);
      await prefs.setDouble('tts_speed', _ttsSpeed);
      await prefs.setDouble('tts_volume', _ttsVolume);
      await prefs.setDouble('haptic_intensity', _hapticIntensity);
    } catch (e) {
      print('Error saving accessibility settings: $e');
    }
  }

  Future<void> speak(String text) async {
    if (_isEnabled) {
      await _voiceService.speak(text);
    }
  }

  Future<String?> listen() async {
    if (_isEnabled) {
      return await _voiceService.listen();
    }
    return null;
  }
}
