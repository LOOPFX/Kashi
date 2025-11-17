import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:kashi_wallet/providers/auth_provider.dart';
import 'package:kashi_wallet/providers/wallet_provider.dart';
import 'package:kashi_wallet/providers/accessibility_provider.dart';
import 'package:intl/intl.dart';

class TransactionHistoryScreen extends StatefulWidget {
  const TransactionHistoryScreen({super.key});

  @override
  State<TransactionHistoryScreen> createState() => _TransactionHistoryScreenState();
}

class _TransactionHistoryScreenState extends State<TransactionHistoryScreen> {
  int _currentIndex = 0;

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
      await walletProvider.fetchTransactions(authProvider.token!);
      
      if (walletProvider.transactions.isEmpty) {
        await accessibility.speak('You have no transactions yet');
      } else {
        await accessibility.speak(
          'You have ${walletProvider.transactions.length} transactions. '
          'Swipe or say next to hear each transaction.'
        );
      }
    }
  }

  Future<void> _speakTransaction(int index) async {
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    final accessibility = Provider.of<AccessibilityProvider>(context, listen: false);
    
    if (index >= 0 && index < walletProvider.transactions.length) {
      final txn = walletProvider.transactions[index];
      await accessibility.speak(txn.audioDescription);
    }
  }

  void _nextTransaction() {
    final walletProvider = Provider.of<WalletProvider>(context, listen: false);
    if (_currentIndex < walletProvider.transactions.length - 1) {
      setState(() => _currentIndex++);
      _speakTransaction(_currentIndex);
    }
  }

  void _previousTransaction() {
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      _speakTransaction(_currentIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletProvider = Provider.of<WalletProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              if (authProvider.token != null) {
                await walletProvider.fetchTransactions(authProvider.token!);
              }
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (authProvider.token != null) {
            await walletProvider.fetchTransactions(authProvider.token!);
          }
        },
        child: walletProvider.isLoading
            ? const Center(child: CircularProgressIndicator())
            : walletProvider.transactions.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.receipt_long,
                          size: 100,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'No transactions yet',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Your transaction history will appear here',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[500],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : Column(
                    children: [
                      // Navigation controls for accessibility
                      Container(
                        padding: const EdgeInsets.all(16),
                        color: Theme.of(context).colorScheme.primaryContainer,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back),
                              iconSize: 36,
                              onPressed: _currentIndex > 0 ? _previousTransaction : null,
                            ),
                            Text(
                              'Transaction ${_currentIndex + 1} of ${walletProvider.transactions.length}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            IconButton(
                              icon: const Icon(Icons.arrow_forward),
                              iconSize: 36,
                              onPressed: _currentIndex < walletProvider.transactions.length - 1
                                  ? _nextTransaction
                                  : null,
                            ),
                          ],
                        ),
                      ),
                      
                      // Transaction list
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: walletProvider.transactions.length,
                          itemBuilder: (context, index) {
                            final txn = walletProvider.transactions[index];
                            final isSelected = index == _currentIndex;
                            
                            return Card(
                              elevation: isSelected ? 8 : 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              color: isSelected 
                                  ? Theme.of(context).colorScheme.primaryContainer
                                  : null,
                              child: InkWell(
                                onTap: () {
                                  setState(() => _currentIndex = index);
                                  _speakTransaction(index);
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              color: txn.type == 'send'
                                                  ? Colors.red.shade50
                                                  : Colors.green.shade50,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Icon(
                                              txn.type == 'send'
                                                  ? Icons.arrow_upward
                                                  : Icons.arrow_downward,
                                              color: txn.type == 'send'
                                                  ? Colors.red.shade700
                                                  : Colors.green.shade700,
                                              size: 32,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  txn.type == 'send' ? 'Sent' : 'Received',
                                                  style: Theme.of(context).textTheme.titleMedium,
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  txn.recipientPhone ?? 'Unknown',
                                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Column(
                                            crossAxisAlignment: CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                txn.formattedAmount,
                                                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                                  color: txn.type == 'send'
                                                      ? Colors.red.shade700
                                                      : Colors.green.shade700,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: _getStatusColor(txn.status),
                                                  borderRadius: BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  txn.status.toUpperCase(),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                      if (txn.description != null && txn.description!.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          txn.description!,
                                          style: Theme.of(context).textTheme.bodyMedium,
                                        ),
                                      ],
                                      const SizedBox(height: 12),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'Ref: ${txn.transactionRef}',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Colors.grey[500],
                                            ),
                                          ),
                                          Text(
                                            DateFormat('MMM dd, yyyy HH:mm').format(txn.timestamp),
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                              color: Colors.grey[500],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _speakTransaction(_currentIndex);
        },
        child: const Icon(Icons.volume_up),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }
}
