import 'package:uuid/uuid.dart';

class Client {
  final String id;
  final String name;
  final String? phone;
  final String? email;
  final DateTime createdAt;

  Client({
    String? id,
    required this.name,
    this.phone,
    this.email,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'email': email,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Client.fromMap(Map<String, dynamic> map) {
    return Client(
      id: map['id'],
      name: map['name'],
      phone: map['phone'],
      email: map['email'],
      createdAt: DateTime.parse(map['created_at']),
    );
  }
}
