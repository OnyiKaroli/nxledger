import 'package:uuid/uuid.dart';

class Payment {
  final String id;
  final String jobId;
  final double amount;
  final String channel; // bank, mobile, cash
  final String? transactionCode;
  final DateTime paymentDate;

  Payment({
    String? id,
    required this.jobId,
    required this.amount,
    required this.channel,
    this.transactionCode,
    DateTime? paymentDate,
  })  : id = id ?? const Uuid().v4(),
        paymentDate = paymentDate ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'job_id': jobId,
      'amount': amount,
      'channel': channel,
      'transaction_code': transactionCode,
      'payment_date': paymentDate.toIso8601String(),
    };
  }

  factory Payment.fromMap(Map<String, dynamic> map) {
    return Payment(
      id: map['id'],
      jobId: map['job_id'],
      amount: (map['amount'] as num).toDouble(),
      channel: map['channel'],
      transactionCode: map['transaction_code'],
      paymentDate: DateTime.parse(map['payment_date']),
    );
  }
}
