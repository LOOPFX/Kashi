import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:kashi_wallet/config/app_config.dart';

class ApiService {
  final String _baseUrl = AppConfig.apiUrl;

  Future<Map<String, dynamic>> register({
    required String username,
    required String phoneNumber,
    required String pin,
    String? voiceTemplate,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'username': username,
        'phoneNumber': phoneNumber,
        'pin': pin,
        if (voiceTemplate != null) 'voiceTemplate': voiceTemplate,
      }),
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> login({
    required String phoneNumber,
    String? pin,
    String? biometricToken,
    String? voiceToken,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'phoneNumber': phoneNumber,
        if (pin != null) 'pin': pin,
        if (biometricToken != null) 'biometricToken': biometricToken,
        if (voiceToken != null) 'voiceToken': voiceToken,
      }),
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> verifyOTP(String phoneNumber, String otp) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'phoneNumber': phoneNumber,
        'otp': otp,
      }),
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> logout(String token) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/logout'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> getBalance(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/balance'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> getTransactionHistory(String token, {
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/transactions/history?limit=$limit&offset=$offset'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> sendMoney({
    required String token,
    required String recipientPhone,
    required double amount,
    String? description,
    String? pin,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/transactions/send'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        'recipientPhone': recipientPhone,
        'amount': amount,
        if (description != null) 'description': description,
        if (pin != null) 'pin': pin,
      }),
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> getAccessibilitySettings(String token) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/user/accessibility'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    return json.decode(response.body);
  }

  Future<Map<String, dynamic>> updateAccessibilitySettings({
    required String token,
    bool? enabled,
    double? ttsSpeed,
    double? ttsVolume,
    double? hapticIntensity,
    bool? highContrast,
    bool? largeText,
  }) async {
    final response = await http.put(
      Uri.parse('$_baseUrl/user/accessibility'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: json.encode({
        if (enabled != null) 'enabled': enabled,
        if (ttsSpeed != null) 'tts_speed': ttsSpeed,
        if (ttsVolume != null) 'tts_volume': ttsVolume,
        if (hapticIntensity != null) 'haptic_intensity': hapticIntensity,
        if (highContrast != null) 'high_contrast': highContrast,
        if (largeText != null) 'large_text': largeText,
      }),
    );

    return json.decode(response.body);
  }
}
