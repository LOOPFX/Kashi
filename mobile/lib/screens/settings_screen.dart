import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/accessibility_provider.dart';
import '../providers/auth_provider.dart';
import '../services/voice_service.dart';
import 'package:vibration/vibration.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final VoiceService _voiceService = VoiceService();
  
  @override
  void initState() {
    super.initState();
    _announceScreen();
  }

  void _announceScreen() async {
    final accessibilityProvider = Provider.of<AccessibilityProvider>(context, listen: false);
    if (accessibilityProvider.settings.ttsEnabled) {
      await _voiceService.speak(
        'Settings screen. You can customize accessibility features, text to speech speed, volume, haptic feedback intensity, and high contrast mode.'
      );
    }
  }

  void _announceChange(String message) async {
    final accessibilityProvider = Provider.of<AccessibilityProvider>(context, listen: false);
    if (accessibilityProvider.settings.ttsEnabled) {
      await _voiceService.speak(message);
    }
    if (accessibilityProvider.settings.hapticEnabled) {
      Vibration.vibrate(duration: 100);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accessibilityProvider = Provider.of<AccessibilityProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final settings = accessibilityProvider.settings;
    final theme = settings.highContrastMode ? ThemeData.dark() : ThemeData.light();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: TextStyle(fontSize: settings.largeFontSize ? 24 : 20),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          iconSize: 32,
          onPressed: () {
            _voiceService.speak('Going back');
            Navigator.pop(context);
          },
          tooltip: 'Go back',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // User Info Section
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Account',
                      style: TextStyle(
                        fontSize: settings.largeFontSize ? 22 : 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Username: ${authProvider.user?.username ?? 'Unknown'}',
                      style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Phone: ${authProvider.user?.phoneNumber ?? 'Unknown'}',
                      style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Accessibility Settings Section
            Text(
              'Accessibility',
              style: TextStyle(
                fontSize: settings.largeFontSize ? 22 : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // TTS Enabled
            Card(
              child: SwitchListTile(
                title: Text(
                  'Text-to-Speech',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Enable voice guidance',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: settings.ttsEnabled,
                onChanged: (value) {
                  accessibilityProvider.updateSettings(
                    settings.copyWith(ttsEnabled: value),
                  );
                  if (value) {
                    _voiceService.speak('Text to speech enabled');
                  }
                  Vibration.vibrate(duration: 100);
                },
              ),
            ),

            // TTS Speed
            if (settings.ttsEnabled) ...[
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Speech Speed: ${settings.speechRate.toStringAsFixed(1)}x',
                        style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                      ),
                      Slider(
                        value: settings.speechRate,
                        min: 0.5,
                        max: 2.0,
                        divisions: 15,
                        label: '${settings.speechRate.toStringAsFixed(1)}x',
                        onChanged: (value) {
                          accessibilityProvider.updateSettings(
                            settings.copyWith(speechRate: value),
                          );
                          _voiceService.setSpeechRate(value);
                        },
                        onChangeEnd: (value) {
                          _announceChange('Speech speed set to ${value.toStringAsFixed(1)}x');
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Slow', style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14)),
                          Text('Fast', style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // TTS Volume
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Speech Volume: ${(settings.speechVolume * 100).toInt()}%',
                        style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                      ),
                      Slider(
                        value: settings.speechVolume,
                        min: 0.0,
                        max: 1.0,
                        divisions: 10,
                        label: '${(settings.speechVolume * 100).toInt()}%',
                        onChanged: (value) {
                          accessibilityProvider.updateSettings(
                            settings.copyWith(speechVolume: value),
                          );
                          _voiceService.setVolume(value);
                        },
                        onChangeEnd: (value) {
                          _announceChange('Speech volume set to ${(value * 100).toInt()} percent');
                        },
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Quiet', style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14)),
                          Text('Loud', style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 16),

            // Haptic Feedback
            Card(
              child: SwitchListTile(
                title: Text(
                  'Haptic Feedback',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Enable vibration feedback',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: settings.hapticEnabled,
                onChanged: (value) {
                  accessibilityProvider.updateSettings(
                    settings.copyWith(hapticEnabled: value),
                  );
                  if (value) {
                    Vibration.vibrate(duration: 200);
                    _voiceService.speak('Haptic feedback enabled');
                  } else {
                    _voiceService.speak('Haptic feedback disabled');
                  }
                },
              ),
            ),

            // High Contrast Mode
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                title: Text(
                  'High Contrast Mode',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Improve visibility with high contrast colors',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: settings.highContrastMode,
                onChanged: (value) {
                  accessibilityProvider.updateSettings(
                    settings.copyWith(highContrastMode: value),
                  );
                  _announceChange(value ? 'High contrast mode enabled' : 'High contrast mode disabled');
                },
              ),
            ),

            // Large Font Size
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                title: Text(
                  'Large Font Size',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Use larger text throughout the app',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: settings.largeFontSize,
                onChanged: (value) {
                  accessibilityProvider.updateSettings(
                    settings.copyWith(largeFontSize: value),
                  );
                  _announceChange(value ? 'Large font size enabled' : 'Large font size disabled');
                },
              ),
            ),

            // Voice Commands
            const SizedBox(height: 8),
            Card(
              child: SwitchListTile(
                title: Text(
                  'Voice Commands',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Enable voice input for actions',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: settings.voiceCommandsEnabled,
                onChanged: (value) {
                  accessibilityProvider.updateSettings(
                    settings.copyWith(voiceCommandsEnabled: value),
                  );
                  _announceChange(value ? 'Voice commands enabled' : 'Voice commands disabled');
                },
              ),
            ),

            const SizedBox(height: 24),

            // Security Section
            Text(
              'Security',
              style: TextStyle(
                fontSize: settings.largeFontSize ? 22 : 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            // Biometric Authentication
            Card(
              child: SwitchListTile(
                title: Text(
                  'Biometric Authentication',
                  style: TextStyle(fontSize: settings.largeFontSize ? 18 : 16),
                ),
                subtitle: Text(
                  'Use fingerprint or face recognition',
                  style: TextStyle(fontSize: settings.largeFontSize ? 16 : 14),
                ),
                value: authProvider.user?.biometricEnabled ?? false,
                onChanged: (value) async {
                  _announceChange(value ? 'Enabling biometric authentication' : 'Disabling biometric authentication');
                  // TODO: Implement biometric toggle in backend
                },
              ),
            ),

            const SizedBox(height: 24),

            // Logout Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.logout, size: 28),
                label: Text(
                  'Logout',
                  style: TextStyle(fontSize: settings.largeFontSize ? 20 : 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  _voiceService.speak('Logging out');
                  await authProvider.logout();
                  if (mounted) {
                    Navigator.of(context).pushReplacementNamed('/login');
                  }
                },
              ),
            ),

            const SizedBox(height: 16),

            // App Version
            Center(
              child: Text(
                'Kashi Wallet v1.0.0',
                style: TextStyle(
                  fontSize: settings.largeFontSize ? 16 : 14,
                  color: Colors.grey,
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _voiceService.dispose();
    super.dispose();
  }
}
