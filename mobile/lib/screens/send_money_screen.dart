import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vibration/vibration.dart';
import 'package:kashi_wallet/providers/auth_provider.dart';
import 'package:kashi_wallet/providers/wallet_provider.dart';
import 'package:kashi_wallet/providers/accessibility_provider.dart';
import 'package:kashi_wallet/config/app_config.dart';

class SendMoneyScreen extends StatefulWidget {
  const SendMoneyScreen({super.key});

  @override
  State<SendMoneyScreen> createState() => _SendMoneyScreenState();
}

class _SendMoneyScreenState extends State<SendMoneyScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _pinController = TextEditingController();
  
  bool _isLoading = false;
  bool _requiresPin = false;

  @override
  void initState() {
    super.initState();
    _speakInstructions();
  }

  Future<void> _speakInstructions() async {
    final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
    await Future.delayed(const Duration(milliseconds: 300));
    await accessibility.speak(
      'Send money screen. Enter recipient phone number and amount. '
      'You can also add an optional description.'
    );
  }

  Future<void> _handleSendMoney() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text.trim());
    
    // Check if re-authentication is required
    if (amount >= AppConfig.reauthThreshold && !_requiresPin) {
      setState(() => _requiresPin = true);
      final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
      await accessibility.speak('This transaction requires PIN confirmation. Please enter your PIN.');
      await _vibrate();
      return;
    }

    setState(() => _isLoading = true);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);

    final success = await walletProvider.sendMoney(
      token: authProvider.token!,
      recipientPhone: _phoneController.text.trim(),
      amount: amount,
      description: _descriptionController.text.trim().isNotEmpty 
          ? _descriptionController.text.trim() 
          : null,
      pin: _requiresPin ? _pinController.text.trim() : null,
    );

    if (!mounted) return;

    if (success) {
      await accessibility.speak(
        'Transaction successful. You sent ${amount.toStringAsFixed(0)} Kwacha to ${_phoneController.text.trim()}.'
      );
      await _vibrate(duration: 200);
      
      Navigator.of(context).pop();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction completed successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      await accessibility.speak('Transaction failed. Please check your details and try again.');
      await _vibrate(duration: 500);
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(walletProvider.error ?? 'Transaction failed'),
          backgroundColor: Colors.red,
        ),
      );
    }

    setState(() => _isLoading = false);
  }

  Future<void> _vibrate({int duration = 100}) async {
    if (await Vibration.hasVibrator() ?? false) {
      Vibration.vibrate(duration: duration);
    }
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = Provider.of<WalletProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Money'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Balance display
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text(
                          'Available Balance',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'MWK ${walletProvider.balance.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Recipient phone
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Recipient Phone Number',
                    hintText: '+265991234567',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter recipient phone number';
                    }
                    if (!value.startsWith('+265')) {
                      return 'Phone number must start with +265';
                    }
                    if (value.length != 13) {
                      return 'Invalid phone number format';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Amount
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Amount (MWK)',
                    hintText: '5000',
                    prefixIcon: Icon(Icons.money),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter amount';
                    }
                    final amount = double.tryParse(value);
                    if (amount == null || amount <= 0) {
                      return 'Please enter a valid amount';
                    }
                    if (amount > walletProvider.balance) {
                      return 'Insufficient balance';
                    }
                    if (amount > AppConfig.maxTransactionAmount) {
                      return 'Amount exceeds maximum limit';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Description (optional)
                TextFormField(
                  controller: _descriptionController,
                  decoration: const InputDecoration(
                    labelText: 'Description (Optional)',
                    hintText: 'Payment for...',
                    prefixIcon: Icon(Icons.note),
                  ),
                  maxLength: 200,
                ),
                const SizedBox(height: 8),

                // PIN field (shown when required)
                if (_requiresPin) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.shade700, width: 2),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(Icons.security, color: Colors.amber.shade700),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'High-value transaction - PIN required',
                                style: TextStyle(
                                  color: Colors.amber.shade900,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _pinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 6,
                          decoration: const InputDecoration(
                            labelText: 'Enter your PIN',
                            hintText: '******',
                            prefixIcon: Icon(Icons.lock),
                            filled: true,
                            fillColor: Colors.white,
                          ),
                          validator: (value) {
                            if (_requiresPin && (value == null || value.isEmpty)) {
                              return 'PIN is required for this transaction';
                            }
                            if (_requiresPin && value!.length < 4) {
                              return 'Invalid PIN';
                            }
                            return null;
                          },
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 32),

                // Send button
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton.icon(
                        onPressed: _handleSendMoney,
                        icon: const Icon(Icons.send),
                        label: const Text('Send Money'),
                      ),
                
                const SizedBox(height: 16),
                
                // Voice command button
                OutlinedButton.icon(
                  onPressed: _isLoading ? null : () async {
                    final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
                    await accessibility.speak('Say the recipient phone number');
                    final phone = await accessibility.listen();
                    if (phone != null && phone.isNotEmpty) {
                      _phoneController.text = phone;
                    }
                  },
                  icon: const Icon(Icons.mic),
                  label: const Text('Use Voice Input'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 56),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
