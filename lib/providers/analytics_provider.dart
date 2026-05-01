import 'package:flutter/material.dart';
import '../models/transaction.dart';
import '../models/sales_data.dart';

class AnalyticsProvider with ChangeNotifier {
  final List<SalesTransaction> _transactions = [];

  List<SalesTransaction> get transactions => _transactions;

  /// Filter transaksi berdasarkan cabang user. Owner bisa lihat semua.
  List<SalesTransaction> getTransactionsForUser(
    String? userBranchId,
    bool isOwner,
  ) {
    if (isOwner) {
      return _transactions;
    }
    return _transactions
        .where((tx) => tx.branchId == (userBranchId ?? 'Pusat'))
        .toList();
  }

  /// Filter transaksi berdasarkan cabang tertentu (untuk dropdown Owner)
  List<SalesTransaction> getTransactionsForBranch(String? branchId) {
    if (branchId == null || branchId == 'ALL') {
      return _transactions;
    }
    return _transactions.where((tx) => tx.branchId == branchId).toList();
  }

  List<SalesTransaction> getTransactionsByDateRange(
    DateTime start,
    DateTime end, {
    String? branchId,
  }) {
    // Normalize dates to include full start and end days
    final startDate = DateTime(start.year, start.month, start.day);
    final endDate = DateTime(end.year, end.month, end.day, 23, 59, 59);

    var filtered = _transactions.where((tx) {
      return tx.date.isAfter(startDate.subtract(const Duration(seconds: 1))) &&
          tx.date.isBefore(endDate.add(const Duration(seconds: 1)));
    }).toList();

    if (branchId != null && branchId != 'ALL') {
      filtered = filtered.where((tx) => tx.branchId == branchId).toList();
    }
    return filtered;
  }

  double get totalRevenue {
    double total = 0;
    for (var tx in _transactions) {
      total += (tx.subtotalAmount - tx.discountAmount);
    }
    return total;
  }

  double get totalCapital {
    double total = 0;
    for (var tx in _transactions) {
      total += tx.totalCapital;
    }
    return total;
  }

  double get totalNetProfit => totalRevenue - totalCapital;

  double get annualRevenue {
    double total = 0;
    for (var tx in _transactions) {
      if (tx.date.year == DateTime.now().year) {
        total += (tx.subtotalAmount - tx.discountAmount);
      }
    }
    return total;
  }

  double get annualCapital {
    double total = 0;
    for (var tx in _transactions) {
      if (tx.date.year == DateTime.now().year) {
        total += tx.totalCapital;
      }
    }
    return total;
  }

  double get annualNetProfit => annualRevenue - annualCapital;

  void addTransaction(SalesTransaction tx) {
    _transactions.add(tx);
    notifyListeners();
  }

  List<SalesData> getDailySales() {
    final Map<String, double> salesMap = {};
    for (var tx in _transactions) {
      final dateStr =
          "${tx.date.year}-${tx.date.month.toString().padLeft(2, '0')}-${tx.date.day.toString().padLeft(2, '0')}";
      salesMap.update(
        dateStr,
        (v) => v + (tx.subtotalAmount - tx.discountAmount),
        ifAbsent: () => (tx.subtotalAmount - tx.discountAmount),
      );
    }
    if (salesMap.isEmpty) return [];
    final List<SalesData> result = [];
    salesMap.forEach((dateStr, amount) {
      result.add(SalesData(DateTime.parse(dateStr), amount));
    });
    result.sort((a, b) => a.date.compareTo(b.date));
    return result;
  }

  List<Map<String, dynamic>> getBestSellers() {
    final Map<String, int> soldQuantities = {};
    final Map<String, String> names = {};
    for (var tx in _transactions) {
      for (var item in tx.items) {
        soldQuantities.update(
          item.product.id,
          (v) => v + item.quantity,
          ifAbsent: () => item.quantity,
        );
        names[item.product.id] = item.product.name;
      }
    }
    if (soldQuantities.isEmpty) return [];
    final List<Map<String, dynamic>> result = [];
    soldQuantities.forEach((id, qty) {
      result.add({'name': names[id], 'sold': qty});
    });
    result.sort((a, b) => (b['sold'] as int).compareTo(a['sold'] as int));
    return result;
  }

  // ==================== EXPORT/IMPORT DATA ====================
  Map<String, dynamic> getAllDataForExport() {
    return {'transactions': _transactions.map((tx) => tx.toMap()).toList()};
  }

  Future<void> importData(Map<String, dynamic> data) async {
    if (data['transactions'] != null) {
      final transactionsList = data['transactions'] as List;
      _transactions.clear();
      _transactions.addAll(
        transactionsList
            .map((tx) => SalesTransaction.fromMap(tx as Map<String, dynamic>))
            .toList(),
      );
    }
    notifyListeners();
  }
}
