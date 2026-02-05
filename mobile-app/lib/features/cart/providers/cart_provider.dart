import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/service_locator.dart';
import '../../../core/services/database_service.dart';
import '../../../core/utils/logger.dart';
import '../../products/models/product.dart';
import '../../transactions/models/transaction.dart';
import '../models/cart_item.dart';

class CartProvider extends ChangeNotifier {
  final _logger = AppLogger('CartProvider');
  final _uuid = const Uuid();

  List<CartItem> _items = [];

  List<CartItem> get items => _items;
  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);
  bool get isEmpty => _items.isEmpty;
  bool get isNotEmpty => _items.isNotEmpty;

  double get subtotal => _items.fold(0.0, (sum, item) => sum + item.subtotal);
  double get tax => subtotal * AppConfig.taxRate;
  double get total => subtotal + tax;

  Future<void> loadCart() async {
    try {
      final database = ServiceLocator.get<DatabaseService>();
      final data = await database.getCartItems();
      _items = data.map((json) => CartItem.fromJson(json)).toList();
      _logger.info('Cart loaded: ${_items.length} items');
      notifyListeners();
    } catch (e) {
      _logger.error('Error loading cart', e);
    }
  }

  Future<void> addToCart(Product product, {int quantity = 1}) async {
    try {
      final database = ServiceLocator.get<DatabaseService>();

      // Check if already in cart
      final existingIndex = _items.indexWhere((i) => i.productId == product.id);

      if (existingIndex >= 0) {
        // Update quantity
        final existing = _items[existingIndex];
        final newQty = existing.quantity + quantity;
        
        if (newQty <= product.stock) {
          _items[existingIndex] = existing.copyWith(quantity: newQty);
          await database.updateCartItemQuantity(product.id, newQty);
        }
      } else {
        // Add new item
        final item = CartItem.fromProduct(product, quantity: quantity);
        _items.add(item);
        await database.addToCart(product.id, product.price, quantity: quantity);
      }

      _logger.info('Added to cart: ${product.name} x$quantity');
      notifyListeners();
    } catch (e) {
      _logger.error('Error adding to cart', e);
    }
  }

  Future<void> updateQuantity(int productId, int quantity) async {
    try {
      final database = ServiceLocator.get<DatabaseService>();
      final index = _items.indexWhere((i) => i.productId == productId);

      if (index >= 0) {
        if (quantity <= 0) {
          _items.removeAt(index);
          await database.removeFromCart(productId);
          _logger.info('Removed from cart: productId=$productId');
        } else {
          _items[index] = _items[index].copyWith(quantity: quantity);
          await database.updateCartItemQuantity(productId, quantity);
          _logger.info('Updated quantity: productId=$productId, qty=$quantity');
        }
        notifyListeners();
      }
    } catch (e) {
      _logger.error('Error updating quantity', e);
    }
  }

  Future<void> removeItem(int productId) async {
    await updateQuantity(productId, 0);
  }

  Future<void> clearCart() async {
    try {
      final database = ServiceLocator.get<DatabaseService>();
      await database.clearCart();
      _items.clear();
      _logger.info('Cart cleared');
      notifyListeners();
    } catch (e) {
      _logger.error('Error clearing cart', e);
    }
  }

  bool contains(int productId) {
    return _items.any((item) => item.productId == productId);
  }

  CartItem? getItem(int productId) {
    try {
      return _items.firstWhere((item) => item.productId == productId);
    } catch (_) {
      return null;
    }
  }

  // Create transaction from cart
  Future<Transaction> checkout(PaymentMethod paymentMethod) async {
    final transaction = Transaction.fromCart(
      _items,
      subtotal: subtotal,
      tax: tax,
      paymentMethod: paymentMethod,
      localId: _uuid.v4(),
    );

    _logger.info('Checkout: ${transaction.localId}, total: ${transaction.totalAmount}');
    return transaction;
  }
}
