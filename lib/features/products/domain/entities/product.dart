class Product {
  final String id;
  final String name;
  final String category;
  final String barcode;
  final int buyPrice;
  final int sellPrice;
  final int stockQty;
  final int minStockAlert;

  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.barcode,
    required this.buyPrice,
    required this.sellPrice,
    required this.stockQty,
    this.minStockAlert = 5,
  });

  factory Product.fromMap(String id, Map<String, dynamic> map) => Product(
        id: id,
        name: map['name'] as String? ?? '',
        category: map['category'] as String? ?? 'Général',
        barcode: map['barcode'] as String? ?? '',
        buyPrice: (map['buyPrice'] as num?)?.toInt() ?? 0,
        sellPrice: (map['sellPrice'] as num?)?.toInt() ?? 0,
        stockQty: (map['stockQty'] as num?)?.toInt() ?? 0,
        minStockAlert: (map['minStockAlert'] as num?)?.toInt() ?? 5,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'category': category,
        'barcode': barcode,
        'buyPrice': buyPrice,
        'sellPrice': sellPrice,
        'stockQty': stockQty,
        'minStockAlert': minStockAlert,
        'updatedAt': DateTime.now().toIso8601String(),
      };
}
