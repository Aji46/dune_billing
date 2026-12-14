import 'package:cloud_firestore/cloud_firestore.dart';

/// Stored at customers/{phone}  (document id = phone number)
class Customer {
  final String phone;
  final String name;
  final double totalSpent;
  final double totalWeight;
  final double due;
  final int visits;
  final DateTime? lastVisit;

  Customer({
    required this.phone,
    required this.name,
    this.totalSpent = 0,
    this.totalWeight = 0,
    this.due = 0,
    this.visits = 0,
    this.lastVisit,
  });

  factory Customer.fromMap(String id, Map<String, dynamic> m) => Customer(
        phone: id,
        name: m['name'] ?? '',
        totalSpent: (m['totalSpent'] ?? 0).toDouble(),
        totalWeight: (m['totalWeight'] ?? 0).toDouble(),
        due: (m['due'] ?? 0).toDouble(),
        visits: (m['visits'] ?? 0).toInt(),
        lastVisit: (m['lastVisit'] as Timestamp?)?.toDate(),
      );
}
