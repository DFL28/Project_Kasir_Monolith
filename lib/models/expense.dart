import 'dart:convert';

class Expense {
  final String id;
  final String title;
  final String category;
  final double amount;
  final DateTime date;
  final String description;
  final String branchId;
  final String userId;
  final String paymentMethod; // 'cash', 'transfer', 'qris'

  Expense({
    required this.id,
    required this.title,
    required this.category,
    required this.amount,
    required this.date,
    required this.description,
    required this.branchId,
    required this.userId,
    this.paymentMethod = 'cash',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'amount': amount,
      'date': date.toIso8601String(),
      'description': description,
      'branchId': branchId,
      'userId': userId,
      'paymentMethod': paymentMethod,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      id: map['id'],
      title: map['title'],
      category: map['category'],
      amount: map['amount'],
      date: DateTime.parse(map['date']),
      description: map['description'] ?? '',
      branchId: map['branchId'],
      userId: map['userId'],
      paymentMethod: map['paymentMethod'] ?? 'cash',
    );
  }

  String toJson() => json.encode(toMap());

  factory Expense.fromJson(String source) => Expense.fromMap(json.decode(source));

  static const List<String> categories = [
    'Listrik & Air',
    'Gaji Karyawan',
    'Sewa Tempat',
    'Perlengkapan Toko',
    'Marketing & Promo',
    'Maintenance',
    'Lainnya',
  ];
}
