class Product {
  final String id;
  String name;
  double price;
  double capitalPrice;
  int stock;
  String imageUrl;
  String? barcode;
  String? size;
  String branchId;

  Product({
    required this.id,
    required this.name,
    required this.price,
    this.capitalPrice = 0.0,
    required this.stock,
    this.imageUrl = 'https://via.placeholder.com/150',
    this.barcode,
    this.size,
    this.branchId = 'Pusat',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'capitalPrice': capitalPrice,
      'stock': stock,
      'imageUrl': imageUrl,
      'barcode': barcode,
      'size': size,
      'branchId': branchId,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'],
      name: map['name'],
      price: (map['price'] as num).toDouble(),
      capitalPrice: (map['capitalPrice'] as num?)?.toDouble() ?? 0.0,
      stock: map['stock'],
      imageUrl: map['imageUrl'] ?? 'https://via.placeholder.com/150',
      barcode: map['barcode'],
      size: map['size'],
      branchId: map['branchId'] ?? 'Pusat',
    );
  }
}

