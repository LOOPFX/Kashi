import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:kashi_wallet/services/api_service.dart';
import 'package:kashi_wallet/models/user_model.dart';
import 'dart:convert';

class AuthProvider with ChangeNotifier {
  final _storage = const FlutterSecureStorage();
  final _apiService = ApiService();
  
  User? _user;
  String? _token;
  bool _isAuthenticated = false;
  bool _isLoading = false;

  User? get user => _user;
  String? get token => _token;
  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    try {
      _token = await _storage.read(key: 'auth_token');
      final userData = await _storage.read(key: 'user_data');
      
      if (_token != null && userData != null) {
        _user = User.fromJson(json.decode(userData));
        _isAuthenticated = true;
        notifyListeners();
      }
    } catch (e) {
      print('Error loading auth state: $e');
    }
  }

  Future<bool> login({
    required String phoneNumber,
    String? pin,
    String? biometricToken,
    String? voiceToken,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.login(
        phoneNumber: phoneNumber,
        pin: pin,
        biometricToken: biometricToken,
        voiceToken: voiceToken,
      );

      if (response['success']) {
        _token = response['data']['token'];
        _user = User.fromJson(response['data']['user']);
        _isAuthenticated = true;

        // Save to secure storage
        await _storage.write(key: 'auth_token', value: _token);
        await _storage.write(key: 'user_data', value: json.encode(_user!.toJson()));

        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      print('Login error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> register({
    required String username,
    required String phoneNumber,
    required String pin,
    String? voiceTemplate,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.register(
        username: username,
        phoneNumber: phoneNumber,
        pin: pin,
        voiceTemplate: voiceTemplate,
      );

      _isLoading = false;
      notifyListeners();
      return response['success'];
    } catch (e) {
      print('Registration error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> verifyOTP(String phoneNumber, String otp) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _apiService.verifyOTP(phoneNumber, otp);
      _isLoading = false;
      notifyListeners();
      return response['success'];
    } catch (e) {
      print('OTP verification error: $e');
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    try {
      if (_token != null) {
        await _apiService.logout(_token!);
      }
    } catch (e) {
      print('Logout error: $e');
    }

    _user = null;
    _token = null;
    _isAuthenticated = false;

    await _storage.delete(key: 'auth_token');
    await _storage.delete(key: 'user_data');

    notifyListeners();
  }
}
