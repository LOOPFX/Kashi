class AppConfig {
  // API Configuration
  static const String baseUrl = 'http://localhost:3000/api';
  static const String apiVersion = 'v1';
  
  // Endpoints
  static const String authEndpoint = '/auth';
  static const String userEndpoint = '/user';
  static const String transactionEndpoint = '/transactions';
  
  // App Configuration
  static const String appName = 'Kashi Wallet';
  static const String appVersion = '1.0.0';
  
  // Accessibility Configuration
  static const double defaultTtsSpeed = 1.0;
  static const double defaultTtsVolume = 1.0;
  static const double defaultHapticIntensity = 0.8;
  static const bool defaultHighContrast = true;
  static const bool defaultLargeText = true;
  
  // Transaction Configuration
  static const double maxTransactionAmount = 1000000.0;
  static const double reauthThreshold = 50000.0;
  
  // Voice Configuration
  static const String defaultLocale = 'en-US';
  static const Duration voiceCommandTimeout = Duration(seconds: 5);
  
  // Storage Keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'user_data';
  static const String accessibilityKey = 'accessibility_settings';
  
  // Get full API URL
  static String get apiUrl => '$baseUrl';
  
  // Get full endpoint URL
  static String getEndpoint(String endpoint) => '$apiUrl$endpoint';
}
