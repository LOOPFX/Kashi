import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kashi_wallet/providers/auth_provider.dart';
import 'package:kashi_wallet/providers/accessibility_provider.dart';
import 'package:kashi_wallet/providers/wallet_provider.dart';
import 'package:kashi_wallet/screens/splash_screen.dart';
import 'package:kashi_wallet/services/voice_service.dart';
import 'package:kashi_wallet/utils/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize voice service
  final voiceService = VoiceService();
  await voiceService.initialize();
  
  runApp(const KashiApp());
}

class KashiApp extends StatelessWidget {
  const KashiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AccessibilityProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
      ],
      child: Consumer<AccessibilityProvider>(
        builder: (context, accessibilityProvider, _) {
          return MaterialApp(
            title: 'Kashi Wallet',
            debugShowCheckedModeBanner: false,
            theme: accessibilityProvider.isHighContrast
                ? AppTheme.highContrastTheme
                : AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.light,
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}
