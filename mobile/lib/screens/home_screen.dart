import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kashi_wallet/providers/auth_provider.dart';
import 'package:kashi_wallet/providers/wallet_provider.dart';
import 'package:kashi_wallet/providers/accessibility_provider.dart';
import 'package:kashi_wallet/screens/send_money_screen.dart';
import 'package:kashi_wallet/screens/transaction_history_screen.dart';
import 'package:kashi_wallet/screens/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);

    if (authProvider.token != null) {
      await walletProvider.fetchBalance(authProvider.token!);
      await walletProvider.fetchTransactions(authProvider.token!);

      // Speak balance
      await accessibility.speak(
        'Your balance is ${walletProvider.balance.toStringAsFixed(0)} Kwacha. '
        'Say check balance, send money, or view transactions.'
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final walletProvider = Provider.of<WalletProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kashi Wallet'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // TODO: Navigate to settings
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (authProvider.token != null) {
            await walletProvider.fetchBalance(authProvider.token!);
            await walletProvider.fetchTransactions(authProvider.token!);
          }
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Balance Card
              Card(
                elevation: 4,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    children: [
                      Text(
                        'Current Balance',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'MWK ${walletProvider.balance.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Action Buttons
              ElevatedButton.icon(
                onPressed: () async {
                  final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
                  await accessibility.speak('Opening send money screen');
                  if (!context.mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SendMoneyScreen()),
                  );
                },
                icon: const Icon(Icons.send),
                label: const Text('Send Money'),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
                  await accessibility.speak('Opening transaction history');
                  if (!context.mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TransactionHistoryScreen()),
                  );
                },
                icon: const Icon(Icons.history),
                label: const Text('Transaction History'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
                  await accessibility.speak('Opening settings');
                  if (!context.mounted) return;
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                  );
                },
                icon: const Icon(Icons.settings),
                label: const Text('Settings'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                ),
              ),
              const SizedBox(height: 32),

              // Recent Transactions
              Text(
                'Recent Transactions',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),

              if (walletProvider.isLoading)
                const Center(child: CircularProgressIndicator())
              else if (walletProvider.transactions.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(32.0),
                    child: Center(
                      child: Text('No transactions yet'),
                    ),
                  ),
                )
              else
                ...walletProvider.transactions.take(5).map((txn) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(
                      txn.type == 'send' ? Icons.arrow_upward : Icons.arrow_downward,
                      color: txn.type == 'send' ? Colors.red : Colors.green,
                    ),
                    title: Text(txn.formattedAmount),
                    subtitle: Text(txn.recipientPhone ?? 'Unknown'),
                    trailing: Text(
                      '${txn.timestamp.day}/${txn.timestamp.month}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                )).toList(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // TODO: Voice command
        },
        child: const Icon(Icons.mic),
      ),
    );
  }
}
