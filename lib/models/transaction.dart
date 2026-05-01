import 'product.dart';

class TransactionItem {
  final Product product;
  int quantity;

  TransactionItem({required this.product, required this.quantity});
  
  double get total => product.price * quantity;

  Map<String, dynamic> toMap() {
    return {
      'product': product.toMap(),
      'quantity': quantity,
    };
  }

  factory TransactionItem.fromMap(Map<String, dynamic> map) {
    return TransactionItem(
      product: Product.fromMap(map['product']),
      quantity: map['quantity'],
    );
  }
}

class SalesTransaction {
  final String id;
  final DateTime date;
  final List<TransactionItem> items;
  final double subtotalAmount;
  final double taxAmount;
  final double discountAmount;
  final double totalAmount;

  SalesTransaction({
    this.branchId = 'Pusat',
    required this.id,
    required this.date,
    required this.items,
    required this.subtotalAmount,
    required this.taxAmount,
    this.discountAmount = 0.0,
    required this.totalAmount,
  });

  final String branchId;

  double get totalCapital {
    double total = 0;
    for (var item in items) {
      total += item.product.capitalPrice * item.quantity;
    }
    return total;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'items': items.map((i) => i.toMap()).toList(),
      'subtotalAmount': subtotalAmount,
      'taxAmount': taxAmount,
      'discountAmount': discountAmount,
      'totalAmount': totalAmount,
      'branchId': branchId,
    };
  }

  factory SalesTransaction.fromMap(Map<String, dynamic> map) {
    return SalesTransaction(
      id: map['id'],
      date: DateTime.parse(map['date']),
      items: (map['items'] as List).map((i) => TransactionItem.fromMap(i)).toList(),
      subtotalAmount: (map['subtotalAmount'] as num).toDouble(),
      taxAmount: (map['taxAmount'] as num).toDouble(),
      discountAmount: (map['discountAmount'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['totalAmount'] as num).toDouble(),
      branchId: map['branchId'] ?? 'Pusat',
    );
  }
}
