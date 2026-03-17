import 'package:uuid/uuid.dart';

enum JobStatus { unpaid, partial, paid }

class Job {
  final String id;
  final String clientId;
  final String title;
  final double totalFee;
  final DateTime createdAt;
  final DateTime? dueDate;
  final String? notes;

  // Derived fields (not in DB)
  final double totalPaid;

  Job({
    String? id,
    required this.clientId,
    required this.title,
    required this.totalFee,
    DateTime? createdAt,
    this.dueDate,
    this.notes,
    this.totalPaid = 0.0,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  double get balance => totalFee - totalPaid;

  JobStatus get status {
    if (totalPaid <= 0) return JobStatus.unpaid;
    if (totalPaid < totalFee) return JobStatus.partial;
    return JobStatus.paid;
  }

  bool get isOverdue {
    if (dueDate == null || status == JobStatus.paid) return false;
    return DateTime.now().isAfter(dueDate!) && balance > 0;
  }

  int get daysOverdue {
    if (!isOverdue || dueDate == null) return 0;
    return DateTime.now().difference(dueDate!).inDays;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'client_id': clientId,
      'title': title,
      'total_fee': totalFee,
      'created_at': createdAt.toIso8601String(),
      'due_date': dueDate?.toIso8601String(),
      'notes': notes,
    };
  }

  factory Job.fromMap(Map<String, dynamic> map, {double totalPaid = 0.0}) {
    return Job(
      id: map['id'],
      clientId: map['client_id'],
      title: map['title'],
      totalFee: (map['total_fee'] as num).toDouble(),
      createdAt: DateTime.parse(map['created_at']),
      dueDate: map['due_date'] != null ? DateTime.parse(map['due_date']) : null,
      notes: map['notes'],
      totalPaid: totalPaid,
    );
  }
}
