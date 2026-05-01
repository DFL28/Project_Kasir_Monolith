import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/database_service.dart';

class InventoryProvider with ChangeNotifier {
  final List<Product> _products = [];
  List<String> _branches = [];

  String? selectedBranchId;

  InventoryProvider() {
    fetchBranches();
    fetchProducts();
  }

  Future<void> fetchBranches() async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final result = await conn.execute("SELECT id FROM branches");
      _branches = result.rows.map((r) => r.assoc()['id']!).toList();
      if (_branches.isEmpty) {
        await conn.execute("INSERT INTO branches (id, name) VALUES ('Pusat', 'Toko Pusat')");
        _branches.add('Pusat');
      }
      notifyListeners();
    } catch (e) { debugPrint('Error fetchBranches: $e'); }
  }

  Future<void> fetchProducts() async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      final result = await conn.execute("SELECT * FROM products");
      _products.clear();
      for (final row in result.rows) {
        final r = row.assoc();
        _products.add(Product(
          id: r['id']!,
          name: r['name']!,
          price: double.tryParse(r['price'] ?? '0') ?? 0.0,
          capitalPrice: double.tryParse(r['capitalPrice'] ?? '0') ?? 0.0,
          stock: int.tryParse(r['stock'] ?? '0') ?? 0,
          imageUrl: r['imageUrl'] ?? '',
          barcode: r['barcode'] ?? '',
          size: r['size'],
          branchId: r['branchId'] ?? 'Pusat',
        ));
      }
      notifyListeners();
    } catch (e) { debugPrint('Error fetchProducts: $e'); }
  }

  void setBranchFilter(String? branchId) {
    selectedBranchId = branchId;
    notifyListeners();
  }

  List<String> getAllBranches() {
    // Merge registered branches with branches found in product data
    final fromProducts = _products.map((p) => p.branchId).toSet();
    final allSet = <String>{..._branches, ...fromProducts};
    return allSet.toList()..sort();
  }

  Future<void> addBranch(String name) async {
    if (!_branches.contains(name)) {
      try {
        final db = DatabaseService();
        final conn = await db.connection;
        await conn.execute("INSERT INTO branches (id, name) VALUES (:id, :name)", {"id": name, "name": name});
        await fetchBranches();
      } catch (e) { debugPrint('Error addBranch: $e'); }
    }
  }

  Future<void> removeBranch(String name) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute("DELETE FROM branches WHERE id = :id", {"id": name});
      await fetchBranches();
    } catch (e) { debugPrint('Error removeBranch: $e'); }
  }

  List<Product> get products => _products;

  List<Product> getDisplayProducts(String? userBranchId, bool isOwner) {
    if (isOwner) {
      if (selectedBranchId == null || selectedBranchId == 'ALL') {
        return _products;
      }
      return _products.where((p) => p.branchId == selectedBranchId).toList();
    } else {
      return _products
          .where((p) => p.branchId == (userBranchId ?? 'Pusat'))
          .toList();
    }
  }

  Future<void> addProduct(Product product) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute(
        "INSERT INTO products (id, name, price, capitalPrice, stock, imageUrl, barcode, size, branchId) "
        "VALUES (:id, :name, :price, :capitalPrice, :stock, :imageUrl, :barcode, :size, :branchId)",
        {
          "id": product.id,
          "name": product.name,
          "price": product.price,
          "capitalPrice": product.capitalPrice,
          "stock": product.stock,
          "imageUrl": product.imageUrl,
          "barcode": product.barcode,
          "size": product.size,
          "branchId": product.branchId,
        }
      );
      await fetchProducts();
    } catch (e) { debugPrint('Error addProduct: $e'); }
  }

  Future<void> updateProduct(
    String productId, {
    String? name,
    double? price,
    double? capitalPrice,
    int? stock,
    String? imageUrl,
    String? barcode,
    String? size,
    String? branchId,
  }) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute(
        "UPDATE products SET "
        "name = COALESCE(:name, name), "
        "price = COALESCE(:price, price), "
        "capitalPrice = COALESCE(:capitalPrice, capitalPrice), "
        "stock = COALESCE(:stock, stock), "
        "imageUrl = COALESCE(:imageUrl, imageUrl), "
        "barcode = COALESCE(:barcode, barcode), "
        "size = COALESCE(:size, size), "
        "branchId = COALESCE(:branchId, branchId) "
        "WHERE id = :id",
        {
          "id": productId,
          "name": name,
          "price": price,
          "capitalPrice": capitalPrice,
          "stock": stock,
          "imageUrl": imageUrl,
          "barcode": barcode,
          "size": size,
          "branchId": branchId,
        }
      );
      await fetchProducts();
    } catch (e) { debugPrint('Error updateProduct: $e'); }
  }

  Future<void> removeProduct(String productId) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute("DELETE FROM products WHERE id = :id", {"id": productId});
      await fetchProducts();
    } catch (e) { debugPrint('Error removeProduct: $e'); }
  }

  Future<void> reduceStock(String productId, int quantity) async {
    try {
      final db = DatabaseService();
      final conn = await db.connection;
      await conn.execute("UPDATE products SET stock = stock - :qty WHERE id = :id AND stock >= :qty", {"qty": quantity, "id": productId});
      await fetchProducts();
    } catch (e) { debugPrint('Error reduceStock: $e'); }
  }

  Product? findByBarcodeOrId(String code, String? userBranchId, bool isOwner) {
    if (code.trim().isEmpty) return null;
    final viewableProducts = getDisplayProducts(userBranchId, isOwner);
    try {
      return viewableProducts.firstWhere(
        (p) => p.barcode == code || p.id == code,
      );
    } catch (_) {
      return null;
    }
  }

  // ==================== EXPORT/IMPORT DATA ====================
  Map<String, dynamic> getAllDataForExport() {
    return {
      'products': _products.map((p) => p.toMap()).toList(),
      'branches': getAllBranches(),
    };
  }

  Future<void> importData(Map<String, dynamic> data) async {
    if (data['products'] != null) {
      final productsList = data['products'] as List;
      _products.clear();
      _products.addAll(
        productsList
            .map((p) => Product.fromMap(p as Map<String, dynamic>))
            .toList(),
      );
    }
    notifyListeners();
  }
}
