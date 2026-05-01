import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense.dart';
import '../models/cashier_shift.dart';
import '../services/database_service.dart';

class FinancialProvider with ChangeNotifier {
  List<Expense> _expenses = [];
  List<CashierShift> _shifts = [];
  CashierShift? _activeShift;

  List<Expense> get expenses => _expenses;
  List<CashierShift> get shifts => _shifts;
  CashierShift? get activeShift => _activeShift;

  final String _expensesKey = 'expenses_data';
  final String _shiftsKey = 'shifts_data';
  final String _activeShiftKey = 'active_shift_data';

  FinancialProvider() {
    loadData();
  }

  // ==================== LOAD & SAVE DATA ====================
  Future<void> loadData() async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      
      final expRes = await conn.execute("SELECT * FROM expenses");
      _expenses.clear();
      for (final r in expRes.rows) {
        final row = r.assoc();
        _expenses.add(Expense(
          id: row['id']!,
          title: row['title']!,
          category: row['category']!,
          amount: double.tryParse(row['amount'] ?? '0') ?? 0.0,
          date: DateTime.parse(row['date']!),
          description: row['description'] ?? '',
          branchId: row['branchId'] ?? 'Pusat',
          userId: row['userId'] ?? 'Unknown',
          paymentMethod: row['paymentMethod'] ?? 'cash',
        ));
      }

      final shfRes = await conn.execute("SELECT * FROM cashier_shifts");
      _shifts.clear();
      for (final r in shfRes.rows) {
        final row = r.assoc();
        _shifts.add(CashierShift(
          id: row['id']!,
          userId: row['userId']!,
          userName: row['userId']!,
          branchId: row['branchId'] ?? 'Pusat',
          startTime: DateTime.parse(row['startTime']!),
          endTime: row['endTime'] != null ? DateTime.parse(row['endTime']!) : null,
          openingCash: double.tryParse(row['openingCash'] ?? '0') ?? 0.0,
          closingCash: double.tryParse(row['closingCash'] ?? '0') ?? 0.0,
          expectedCash: double.tryParse(row['expectedCash'] ?? '0') ?? 0.0,
          totalSales: double.tryParse(row['totalSales'] ?? '0') ?? 0.0,
          totalExpenses: double.tryParse(row['totalExpenses'] ?? '0') ?? 0.0,
          status: row['status'] ?? 'open',
          notes: row['notes'],
        ));
      }

      _activeShift = null;
      try { _activeShift = _shifts.firstWhere((s) => s.status == 'open'); } catch (_) {}

      notifyListeners();
    } catch (e) {
      debugPrint('Error loading financial data: $e');
    }
  }

  Future<void> saveData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      await prefs.setString(
        _expensesKey,
        json.encode(_expenses.map((e) => e.toMap()).toList()),
      );
      
      await prefs.setString(
        _shiftsKey,
        json.encode(_shifts.map((s) => s.toMap()).toList()),
      );

      if (_activeShift != null) {
        await prefs.setString(_activeShiftKey, json.encode(_activeShift!.toMap()));
      } else {
        await prefs.remove(_activeShiftKey);
      }
    } catch (e) {
      debugPrint('Error saving financial data: $e');
    }
  }

  // ==================== EXPENSE METHODS ====================
  Future<void> addExpense(Expense expense) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final dt = expense.date;
      final dStr = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
      await conn.execute(
        "INSERT INTO expenses (id, title, category, amount, date, description, branchId, userId, paymentMethod) "
        "VALUES (:id, :title, :category, :amount, :date, :description, :branchId, :userId, :paymentMethod)",
        {
          "id": expense.id,
          "title": expense.title,
          "category": expense.category,
          "amount": expense.amount,
          "date": dStr,
          "description": expense.description,
          "branchId": expense.branchId,
          "userId": expense.userId,
          "paymentMethod": expense.paymentMethod,
        }
      );
      await loadData();
    } catch (e) { debugPrint('Error Add Expense: $e'); }
  }

  Future<void> updateExpense(String id, {
    String? title,
    String? category,
    double? amount,
    DateTime? date,
    String? description,
    String? paymentMethod,
  }) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final dStr = date != null ? "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}" : null;
      await conn.execute(
        "UPDATE expenses SET "
        "title = COALESCE(:title, title), "
        "category = COALESCE(:category, category), "
        "amount = COALESCE(:amount, amount), "
        "date = COALESCE(:date, date), "
        "description = COALESCE(:description, description), "
        "paymentMethod = COALESCE(:paymentMethod, paymentMethod) "
        "WHERE id = :id",
        {
          "id": id,
          "title": title,
          "category": category,
          "amount": amount,
          "date": dStr,
          "description": description,
          "paymentMethod": paymentMethod,
        }
      );
      await loadData();
    } catch (e) { debugPrint('Error Update Expense: $e'); }
  }

  Future<void> deleteExpense(String id) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute("DELETE FROM expenses WHERE id = :id", {"id": id});
      await loadData();
    } catch (e) { debugPrint('Error Delete Expense: $e'); }
  }

  List<Expense> getExpensesByDateRange(DateTime start, DateTime end, {String? branchId}) {
    var filtered = _expenses.where((e) {
      return e.date.isAfter(start.subtract(const Duration(days: 1))) &&
             e.date.isBefore(end.add(const Duration(days: 1)));
    }).toList();

    if (branchId != null && branchId.isNotEmpty) {
      filtered = filtered.where((e) => e.branchId == branchId).toList();
    }

    return filtered;
  }

  double getTotalExpensesByDateRange(DateTime start, DateTime end, {String? branchId}) {
    return getExpensesByDateRange(start, end, branchId: branchId)
        .fold(0, (sum, e) => sum + e.amount);
  }

  Map<String, double> getExpensesByCategory(DateTime start, DateTime end, {String? branchId}) {
    final expenses = getExpensesByDateRange(start, end, branchId: branchId);
    final Map<String, double> result = {};
    
    for (var expense in expenses) {
      result[expense.category] = (result[expense.category] ?? 0) + expense.amount;
    }
    
    return result;
  }

  // ==================== SHIFT METHODS ====================
  Future<void> startShift(CashierShift shift) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final dt = shift.startTime;
      final stStr = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
      await conn.execute(
        "INSERT INTO cashier_shifts (id, userId, startTime, openingCash, closingCash, expectedCash, totalSales, totalExpenses, status, branchId) "
        "VALUES (:id, :userId, :st, :oc, 0, 0, 0, 0, 'open', :bid)",
        {
          "id": shift.id,
          "userId": shift.userId,
          "st": stStr,
          "oc": shift.openingCash,
          "bid": shift.branchId,
        }
      );
      await loadData();
    } catch (e) { debugPrint('Error Start Shift: $e'); }
  }

  Future<void> endShift(String shiftId, {
    required double closingCash,
    required double totalSales,
    required double totalExpenses,
    String? notes,
  }) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final expected = _activeShift != null ? _activeShift!.openingCash + totalSales - totalExpenses : 0;
      final dt = DateTime.now();
      final etStr = "${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}";
      await conn.execute(
        "UPDATE cashier_shifts SET "
        "endTime = :et, closingCash = :cc, expectedCash = :ec, totalSales = :ts, totalExpenses = :te, status = 'closed', notes = :notes "
        "WHERE id = :id",
        {
          "et": etStr,
          "cc": closingCash,
          "ec": expected,
          "ts": totalSales,
          "te": totalExpenses,
          "notes": notes,
          "id": shiftId,
        }
      );
      await loadData();
    } catch (e) { debugPrint('Error End Shift: $e'); }
  }

  Future<void> updateActiveShiftSales(double amount) async {
    if (_activeShift != null) {
      try {
        final db = DatabaseService();
        final conn = await db.connection;
        await conn.execute(
          "UPDATE cashier_shifts SET totalSales = totalSales + :amount, expectedCash = expectedCash + :amount WHERE id = :id",
          {"amount": amount, "id": _activeShift!.id}
        );
        await loadData();
      } catch (e) { debugPrint('Error updateActiveShiftSales: $e'); }
    }
  }

  Future<void> updateShiftNotes(String shiftId, String notes) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute(
        "UPDATE cashier_shifts SET notes = :notes WHERE id = :id",
        {"notes": notes, "id": shiftId}
      );
      await loadData();
    } catch (e) { debugPrint('Error updateShiftNotes: $e'); }
  }

  List<CashierShift> getShiftsByDateRange(DateTime start, DateTime end, {String? branchId, String? userId}) {
    var filtered = _shifts.where((s) {
      return s.startTime.isAfter(start.subtract(const Duration(days: 1))) &&
             s.startTime.isBefore(end.add(const Duration(days: 1)));
    }).toList();

    if (branchId != null && branchId.isNotEmpty) {
      filtered = filtered.where((s) => s.branchId == branchId).toList();
    }

    if (userId != null && userId.isNotEmpty) {
      filtered = filtered.where((s) => s.userId == userId).toList();
    }

    return filtered;
  }

  CashierShift? getShiftById(String id) {
    try {
      return _shifts.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  // ==================== FINANCIAL REPORT METHODS ====================
  Map<String, dynamic> getFinancialSummary({
    required DateTime start,
    required DateTime end,
    String? branchId,
  }) {
    final expenses = getExpensesByDateRange(start, end, branchId: branchId);
    final shifts = getShiftsByDateRange(start, end, branchId: branchId);

    final totalRevenue = shifts.fold<double>(0, (sum, s) => sum + s.totalSales);
    final totalExpenses = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final totalShiftExpenses = shifts.fold<double>(0, (sum, s) => sum + s.totalExpenses);
    final netProfit = totalRevenue - totalExpenses - totalShiftExpenses;
    final totalTransactions = shifts.fold<int>(0, (sum, s) => sum + (s.totalSales > 0 ? 1 : 0));

    return {
      'totalRevenue': totalRevenue,
      'totalExpenses': totalExpenses + totalShiftExpenses,
      'netProfit': netProfit,
      'totalTransactions': shifts.length,
      'averageTransaction': totalRevenue > 0 ? totalRevenue / totalTransactions : 0,
      'profitMargin': totalRevenue > 0 ? (netProfit / totalRevenue) * 100 : 0,
    };
  }

  List<Map<String, dynamic>> getDailyFinancialData({
    required DateTime start,
    required DateTime end,
    String? branchId,
  }) {
    final List<Map<String, dynamic>> dailyData = [];
    DateTime current = start;

    while (current.isBefore(end) || current.isAtSameMomentAs(end)) {
      final dayEnd = DateTime(current.year, current.month, current.day, 23, 59, 59);
      final dayExpenses = getTotalExpensesByDateRange(current, dayEnd, branchId: branchId);
      
      final dayShifts = getShiftsByDateRange(current, dayEnd, branchId: branchId);
      final dayRevenue = dayShifts.fold<double>(0, (sum, s) => sum + s.totalSales);
      final dayShiftExpenses = dayShifts.fold<double>(0, (sum, s) => sum + s.totalExpenses);
      final dayProfit = dayRevenue - dayExpenses - dayShiftExpenses;

      dailyData.add({
        'date': current,
        'revenue': dayRevenue,
        'expenses': dayExpenses + dayShiftExpenses,
        'profit': dayProfit,
        'transactions': dayShifts.length,
      });

      current = current.add(const Duration(days: 1));
    }

    return dailyData;
  }

  // ==================== EXPORT DATA ====================
  Map<String, List<Map<String, dynamic>>> getAllDataForExport() {
    return {
      'expenses': _expenses.map((e) => e.toMap()).toList(),
      'shifts': _shifts.map((s) => s.toMap()).toList(),
    };
  }

  Future<void> importData(Map<String, dynamic> data) async {
    if (data['expenses'] != null) {
      final expensesList = data['expenses'] as List;
      _expenses = expensesList.map((e) => Expense.fromMap(e as Map<String, dynamic>)).toList();
    }

    if (data['shifts'] != null) {
      final shiftsList = data['shifts'] as List;
      _shifts = shiftsList.map((s) => CashierShift.fromMap(s as Map<String, dynamic>)).toList();
    }

    _activeShift = null;
    await saveData();
    notifyListeners();
  }

  Future<void> clearAllData() async {
    _expenses = [];
    _shifts = [];
    _activeShift = null;
    await saveData();
    notifyListeners();
  }
}
