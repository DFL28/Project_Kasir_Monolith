import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/transaction.dart';

class CartProvider with ChangeNotifier {
  final Map<String, TransactionItem> _items = {};

  Map<String, TransactionItem> get items => _items;

  double get subtotalAmount {
    double total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.product.price * cartItem.quantity;
    });
    return total;
  }

  double _discountAmount = 0.0;
  double get discountAmount => _discountAmount;

  void setDiscount(double amount) {
    _discountAmount = amount;
    notifyListeners();
  }

  double taxAmount(double taxRate) {
    double taxable = subtotalAmount - _discountAmount;
    if (taxable < 0) taxable = 0;
    return taxable * taxRate;
  }
  
  double totalAmount(double taxRate) {
    double taxable = subtotalAmount - _discountAmount;
    if (taxable < 0) taxable = 0;
    return taxable + taxAmount(taxRate);
  }
  void addItem(Product product) {
    if (_items.containsKey(product.id)) {
      _items.update(
        product.id,
        (existingCartItem) => TransactionItem(
          product: existingCartItem.product,
          quantity: existingCartItem.quantity + 1,
        ),
      );
    } else {
      _items.putIfAbsent(
        product.id,
        () => TransactionItem(product: product, quantity: 1),
      );
    }
    notifyListeners();
  }

  void removeItem(String productId) {
    if (_items.containsKey(productId)) {
      if (_items[productId]!.quantity > 1) {
        _items.update(
          productId,
          (existingCartItem) => TransactionItem(
            product: existingCartItem.product,
            quantity: existingCartItem.quantity - 1,
          ),
        );
      } else {
        _items.remove(productId);
      }
      notifyListeners();
    }
  }

  void clear() {
    _items.clear();
    _discountAmount = 0.0;
    notifyListeners();
  }
}
