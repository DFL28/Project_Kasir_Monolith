import 'dart:convert';

class CashierShift {
  final String id;
  final String userId;
  final String userName;
  final String branchId;
  final DateTime startTime;
  final DateTime? endTime;
  final double openingCash;
  final double closingCash;
  final double expectedCash;
  final double totalSales;
  final double totalExpenses;
  final String status; // 'open', 'closed', 'active'
  final String? notes;

  CashierShift({
    required this.id,
    required this.userId,
    required this.userName,
    required this.branchId,
    required this.startTime,
    this.endTime,
    required this.openingCash,
    required this.closingCash,
    required this.expectedCash,
    required this.totalSales,
    required this.totalExpenses,
    this.status = 'open',
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'userName': userName,
      'branchId': branchId,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime?.toIso8601String(),
      'openingCash': openingCash,
      'closingCash': closingCash,
      'expectedCash': expectedCash,
      'totalSales': totalSales,
      'totalExpenses': totalExpenses,
      'status': status,
      'notes': notes,
    };
  }

  factory CashierShift.fromMap(Map<String, dynamic> map) {
    return CashierShift(
      id: map['id'],
      userId: map['userId'],
      userName: map['userName'],
      branchId: map['branchId'],
      startTime: DateTime.parse(map['startTime']),
      endTime: map['endTime'] != null ? DateTime.parse(map['endTime']) : null,
      openingCash: map['openingCash'],
      closingCash: map['closingCash'],
      expectedCash: map['expectedCash'],
      totalSales: map['totalSales'],
      totalExpenses: map['totalExpenses'],
      status: map['status'] ?? 'open',
      notes: map['notes'],
    );
  }

  String toJson() => json.encode(toMap());

  factory CashierShift.fromJson(String source) =>
      CashierShift.fromMap(json.decode(source));

  double get cashDifference => closingCash - expectedCash;
  
  bool get hasShortage => cashDifference < 0;
  bool get hasOverage => cashDifference > 0;
}
