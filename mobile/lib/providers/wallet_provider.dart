import 'package:flutter/foundation.dart';
import 'package:kashi_wallet/services/api_service.dart';
import 'package:kashi_wallet/models/transaction_model.dart';

class WalletProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  
  double _balance = 0.0;
  List<Transaction> _transactions = [];
  bool _isLoading = false;
  String? _error;

  double get balance => _balance;
  List<Transaction> get transactions => _transactions;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchBalance(String token) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getBalance(token);
      if (response['success']) {
        _balance = response['data']['balance'].toDouble();
      }
    } catch (e) {
      _error = 'Failed to fetch balance: $e';
      print(_error);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchTransactions(String token) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.getTransactionHistory(token);
      if (response['success']) {
        _transactions = (response['data']['transactions'] as List)
            .map((json) => Transaction.fromJson(json))
            .toList();
      }
    } catch (e) {
      _error = 'Failed to fetch transactions: $e';
      print(_error);
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> sendMoney({
    required String token,
    required String recipientPhone,
    required double amount,
    String? description,
    String? pin,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _apiService.sendMoney(
        token: token,
        recipientPhone: recipientPhone,
        amount: amount,
        description: description,
        pin: pin,
      );

      if (response['success']) {
        // Refresh balance and transactions
        await fetchBalance(token);
        await fetchTransactions(token);
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      _error = 'Failed to send money: $e';
      print(_error);
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }
}
