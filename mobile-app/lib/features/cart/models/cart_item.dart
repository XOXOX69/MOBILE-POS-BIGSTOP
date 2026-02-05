import '../../products/models/product.dart';

class CartItem {
  final int id;
  final int productId;
  final String name;
  final String? sku;
  final String? imageUrl;
  final double price;
  int quantity;
  final int stock;
  final DateTime addedAt;

  CartItem({
    required this.id,
    required this.productId,
    required this.name,
    this.sku,
    this.imageUrl,
    required this.price,
    this.quantity = 1,
    this.stock = 0,
    required this.addedAt,
  });

  factory CartItem.fromProduct(Product product, {int quantity = 1}) {
    return CartItem(
      id: 0,
      productId: product.id,
      name: product.name,
      sku: product.sku,
      imageUrl: product.imageUrl,
      price: product.price,
      quantity: quantity,
      stock: product.stock,
      addedAt: DateTime.now(),
    );
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      id: json['id'] as int? ?? 0,
      productId: json['productId'] as int,
      name: json['name'] as String,
      sku: json['sku'] as String?,
      imageUrl: json['imageUrl'] as String?,
      price: (json['price'] as num).toDouble(),
      quantity: json['quantity'] as int? ?? 1,
      stock: json['stock'] as int? ?? 0,
      addedAt: json['addedAt'] != null
          ? DateTime.parse(json['addedAt'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'productId': productId,
      'name': name,
      'sku': sku,
      'imageUrl': imageUrl,
      'price': price,
      'quantity': quantity,
      'stock': stock,
      'addedAt': addedAt.toIso8601String(),
    };
  }

  double get subtotal => price * quantity;

  bool get canIncrease => quantity < stock;
  bool get canDecrease => quantity > 1;

  CartItem copyWith({
    int? id,
    int? productId,
    String? name,
    String? sku,
    String? imageUrl,
    double? price,
    int? quantity,
    int? stock,
  }) {
    return CartItem(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      imageUrl: imageUrl ?? this.imageUrl,
      price: price ?? this.price,
      quantity: quantity ?? this.quantity,
      stock: stock ?? this.stock,
      addedAt: addedAt,
    );
  }

  @override
  String toString() => 'CartItem(productId: $productId, name: $name, qty: $quantity)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CartItem &&
          runtimeType == other.runtimeType &&
          productId == other.productId;

  @override
  int get hashCode => productId.hashCode;
}


class Cart {
  final List<CartItem> items;

  Cart({List<CartItem>? items}) : items = items ?? [];

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.subtotal);

  double get tax => subtotal * 0.12; // 12% VAT

  double get total => subtotal + tax;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;

  bool contains(int productId) =>
      items.any((item) => item.productId == productId);

  CartItem? getItem(int productId) {
    try {
      return items.firstWhere((item) => item.productId == productId);
    } catch (_) {
      return null;
    }
  }

  Cart copyWith({List<CartItem>? items}) {
    return Cart(items: items ?? this.items);
  }
}
