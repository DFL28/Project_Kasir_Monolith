import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/cashier_shift.dart';
import '../services/database_service.dart';

class AuthProvider with ChangeNotifier {
  User? _currentUser;
  CashierShift? _activeShift;

  final List<User> _users = [];

  User? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isOwner => _currentUser?.role == UserRole.owner;
  bool get isAdmin => _currentUser?.role == UserRole.admin;
  bool get isKaryawan => _currentUser?.role == UserRole.karyawan;
  bool get isManager =>
      _currentUser?.role == UserRole.admin ||
      _currentUser?.role == UserRole.owner;
  String? get userBranchId => _currentUser?.branchId;
  List<User> get users => _users;
  CashierShift? get activeShift => _activeShift;

  final String _activeShiftKey = 'active_shift_data';

  AuthProvider() {
    _loadActiveShift();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final result = await conn.execute("SELECT * FROM users");
      _users.clear();
      for (final row in result.rows) {
        final r = row.assoc();
        _users.add(User(
          id: r['id']!,
          name: r['name']!,
          username: r['username']!,
          password: r['password']!,
          role: UserRole.values.firstWhere(
            (e) => e.toString().split('.').last == r['role']!,
            orElse: () => UserRole.karyawan,
          ),
          joinDate: DateTime.tryParse(r['joinDate'] ?? '') ?? DateTime.now(),
          branchId: r['branchId'] ?? 'Pusat',
          baseSalary: double.tryParse(r['baseSalary'] ?? '0') ?? 0.0,
          kasbon: double.tryParse(r['kasbon'] ?? '0') ?? 0.0,
          profileImageUrl: r['profileImageUrl'],
        ));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetch users: $e');
    }
  }

  Future<String?> login(String username, String password) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      
      final result = await conn.execute(
        "SELECT * FROM users WHERE username = :username AND password = :password",
        {
          "username": username,
          "password": password
        }
      );
      
      if (result.rows.isNotEmpty) {
        final row = result.rows.first.assoc();
        _currentUser = User(
          id: row['id']!,
          name: row['name']!,
          username: row['username']!,
          password: row['password']!,
          role: UserRole.values.firstWhere(
            (e) => e.toString().split('.').last == row['role']!,
            orElse: () => UserRole.karyawan,
          ),
          joinDate: DateTime.tryParse(row['joinDate'] ?? '') ?? DateTime.now(),
          branchId: row['branchId'] ?? 'Pusat',
        );
        notifyListeners();
        return null; // Sukses
      }
      return 'Username atau password salah!';
    } catch (e) {
      debugPrint('Error Login: $e');
      if (e is UnsupportedError) {
        return e.message;
      }
      return 'Gagal terhubung ke database: $e';
    }
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }

  Future<void> addUser(User user) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final j = user.joinDate;
      final joinDateStr = "${j.year}-${j.month.toString().padLeft(2, '0')}-${j.day.toString().padLeft(2, '0')} ${j.hour.toString().padLeft(2, '0')}:${j.minute.toString().padLeft(2, '0')}:${j.second.toString().padLeft(2, '0')}";
      
      await conn.execute(
        "INSERT INTO users (id, name, username, password, role, baseSalary, kasbon, joinDate, branchId) "
        "VALUES (:id, :name, :username, :password, :role, :baseSalary, :kasbon, :joinDate, :branchId)",
        {
          "id": user.id,
          "name": user.name,
          "username": user.username,
          "password": user.password,
          "role": user.role.toString().split('.').last,
          "baseSalary": user.baseSalary,
          "kasbon": user.kasbon,
          "joinDate": joinDateStr,
          "branchId": user.branchId,
        }
      );
      await fetchUsers();
    } catch (e) {
      debugPrint('Error Add User: $e');
      rethrow;
    }
  }

  Future<void> updateUser(
    String id, {
    String? name,
    String? username,
    String? password,
    double? baseSalary,
    double? kasbon,
    String? profileImageUrl,
    DateTime? joinDate,
    UserRole? role,
    String? branchId,
  }) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final jt = joinDate;
      final joinDateStr = jt != null ? "${jt.year}-${jt.month.toString().padLeft(2, '0')}-${jt.day.toString().padLeft(2, '0')} ${jt.hour.toString().padLeft(2, '0')}:${jt.minute.toString().padLeft(2, '0')}:${jt.second.toString().padLeft(2, '0')}" : null;
      
      await conn.execute(
        "UPDATE users SET "
        "name = COALESCE(:name, name), "
        "username = COALESCE(:username, username), "
        "password = COALESCE(:password, password), "
        "role = COALESCE(:role, role), "
        "baseSalary = COALESCE(:baseSalary, baseSalary), "
        "kasbon = COALESCE(:kasbon, kasbon), "
        "joinDate = COALESCE(:joinDate, joinDate), "
        "branchId = COALESCE(:branchId, branchId) "
        "WHERE id = :id",
        {
          "id": id,
          "name": name,
          "username": username,
          "password": password,
          "role": role?.toString().split('.').last,
          "baseSalary": baseSalary,
          "kasbon": kasbon,
          "joinDate": joinDateStr,
          "branchId": branchId,
        }
      );
      await fetchUsers();
    } catch (e) {
      debugPrint('Error Update User: $e');
      rethrow;
    }
  }

  Future<void> removeUser(String id) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute("DELETE FROM users WHERE id = :id", {"id": id});
      await fetchUsers();
    } catch (e) {
      debugPrint('Error Remove User: $e');
    }
  }

  // ==================== SHIFT METHODS ====================
  void setActiveShift(CashierShift? shift) {
    _activeShift = shift;
    notifyListeners();
  }

  Future<void> _loadActiveShift() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final shiftJson = prefs.getString(_activeShiftKey);
      if (shiftJson != null && _currentUser != null) {
        _activeShift = CashierShift.fromMap(json.decode(shiftJson));
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error loading active shift: $e');
    }
  }

  // ==================== EXPORT/IMPORT DATA ====================
  Map<String, dynamic> getAllDataForExport() {
    return {
      'users': _users.map((u) => u.toMap()).toList(),
      'currentUser': _currentUser?.toMap(),
    };
  }

  Future<void> importData(Map<String, dynamic> data) async {
    if (data['users'] != null) {
      final usersList = data['users'] as List;
      _users.clear();
      _users.addAll(
        usersList.map((u) => User.fromMap(u as Map<String, dynamic>)).toList(),
      );
    }
    notifyListeners();
  }
}
