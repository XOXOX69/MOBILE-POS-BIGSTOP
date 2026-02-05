import '../../cart/models/cart_item.dart';

enum TransactionStatus { pending, completed, cancelled, synced, failed }
enum PaymentMethod { cash, card, ewallet, qrCode }

class Transaction {
  final String localId;
  final int? serverId;
  final List<TransactionItem> items;
  final double totalAmount;
  final double taxAmount;
  final PaymentMethod paymentMethod;
  final TransactionStatus status;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final String? syncError;

  Transaction({
    required this.localId,
    this.serverId,
    required this.items,
    required this.totalAmount,
    required this.taxAmount,
    required this.paymentMethod,
    this.status = TransactionStatus.pending,
    required this.createdAt,
    this.syncedAt,
    this.syncError,
  });

  factory Transaction.fromCart(
    List<CartItem> cartItems, {
    required double subtotal,
    required double tax,
    required PaymentMethod paymentMethod,
    required String localId,
  }) {
    return Transaction(
      localId: localId,
      items: cartItems.map((item) => TransactionItem.fromCartItem(item)).toList(),
      totalAmount: subtotal + tax,
      taxAmount: tax,
      paymentMethod: paymentMethod,
      createdAt: DateTime.now(),
    );
  }

  factory Transaction.fromJson(Map<String, dynamic> json) {
    return Transaction(
      localId: json['localId'] as String,
      serverId: json['serverId'] as int?,
      items: (json['items'] as List)
          .map((e) => TransactionItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalAmount: (json['totalAmount'] as num).toDouble(),
      taxAmount: (json['taxAmount'] as num).toDouble(),
      paymentMethod: PaymentMethod.values.firstWhere(
        (e) => e.name.toUpperCase() == (json['paymentMethod'] as String).toUpperCase(),
        orElse: () => PaymentMethod.cash,
      ),
      status: TransactionStatus.values.firstWhere(
        (e) => e.name.toUpperCase() == (json['status'] as String).toUpperCase(),
        orElse: () => TransactionStatus.pending,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
      syncedAt: json['syncedAt'] != null
          ? DateTime.parse(json['syncedAt'] as String)
          : null,
      syncError: json['syncError'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'localId': localId,
      'serverId': serverId,
      'items': items.map((e) => e.toJson()).toList(),
      'totalAmount': totalAmount,
      'taxAmount': taxAmount,
      'paymentMethod': paymentMethod.name.toUpperCase(),
      'status': status.name.toUpperCase(),
      'createdAt': createdAt.toIso8601String(),
      'syncedAt': syncedAt?.toIso8601String(),
      'syncError': syncError,
    };
  }

  // For syncing with backend
  Map<String, dynamic> toSyncPayload() {
    return {
      'localId': localId,
      'items': items.map((e) => e.toSyncPayload()).toList(),
      'total': totalAmount,
      'paymentMethod': paymentMethod.name.toUpperCase(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  bool get isSynced => status == TransactionStatus.synced;
  bool get isPending => status == TransactionStatus.pending;
  bool get isFailed => status == TransactionStatus.failed;

  Transaction copyWith({
    int? serverId,
    TransactionStatus? status,
    DateTime? syncedAt,
    String? syncError,
  }) {
    return Transaction(
      localId: localId,
      serverId: serverId ?? this.serverId,
      items: items,
      totalAmount: totalAmount,
      taxAmount: taxAmount,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      createdAt: createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      syncError: syncError ?? this.syncError,
    );
  }
}


class TransactionItem {
  final int productId;
  final String name;
  final int quantity;
  final double price;

  TransactionItem({
    required this.productId,
    required this.name,
    required this.quantity,
    required this.price,
  });

  factory TransactionItem.fromCartItem(CartItem item) {
    return TransactionItem(
      productId: item.productId,
      name: item.name,
      quantity: item.quantity,
      price: item.price,
    );
  }

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      productId: json['productId'] as int,
      name: json['name'] as String? ?? '',
      quantity: json['quantity'] as int,
      price: (json['price'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'quantity': quantity,
      'price': price,
    };
  }

  Map<String, dynamic> toSyncPayload() {
    return {
      'productId': productId,
      'quantity': quantity,
      'price': price,
    };
  }

  double get subtotal => price * quantity;
}
