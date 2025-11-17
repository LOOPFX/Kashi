class Transaction {
  final String id;
  final String transactionRef;
  final double amount;
  final String type;
  final String status;
  final String? description;
  final String? recipientPhone;
  final DateTime timestamp;
  final DateTime? completedAt;

  Transaction({
    required this.id,
    required this.transactionRef,
    required this.amount,
    required this.type,
    required this.status,
    this.description,
    this.recipientPhone,
    required this.timestamp,
    this.completedAt,
  });

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      id: json['id'],
      transactionRef: json['transactionRef'],
      amount: json['amount'].toDouble(),
      type: json['type'],
      status: json['status'],
      description: json['description'],
      recipientPhone: json['recipientPhone'],
      timestamp: DateTime.parse(json['timestamp']),
      completedAt: json['completedAt'] != null 
          ? DateTime.parse(json['completedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'transactionRef': transactionRef,
      'amount': amount,
      'type': type,
      'status': status,
      'description': description,
      'recipientPhone': recipientPhone,
      'timestamp': timestamp.toIso8601String(),
      'completedAt': completedAt?.toIso8601String(),
    };
  }

  String get formattedAmount => 'MWK ${amount.toStringAsFixed(2)}';
  
  String get audioDescription {
    if (type == 'send') {
      return 'Sent ${amount.toStringAsFixed(0)} Kwacha to $recipientPhone on ${_formatDate(timestamp)}';
    } else {
      return 'Received ${amount.toStringAsFixed(0)} Kwacha on ${_formatDate(timestamp)}';
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
