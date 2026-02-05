import 'package:flutter/material.dart';
import '../../../core/config/api_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/service_locator.dart';
import '../../../core/services/database_service.dart';
import '../../../core/services/connectivity_service.dart';
import '../../../core/utils/logger.dart';
import '../models/product.dart';

class ProductsProvider extends ChangeNotifier {
  final _logger = AppLogger('ProductsProvider');

  List<Product> _products = [];
  List<String> _categories = [];
  bool _isLoading = false;
  String? _error;
  String _searchQuery = '';
  String? _selectedCategory;

  List<Product> get products => _filteredProducts;
  List<String> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get searchQuery => _searchQuery;
  String? get selectedCategory => _selectedCategory;

  List<Product> get _filteredProducts {
    var filtered = _products;

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((p) =>
          p.name.toLowerCase().contains(query) ||
          p.sku.toLowerCase().contains(query)).toList();
    }

    if (_selectedCategory != null) {
      filtered = filtered.where((p) => p.category == _selectedCategory).toList();
    }

    return filtered;
  }

  Future<void> loadProducts({bool forceRefresh = false}) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final connectivity = ServiceLocator.get<ConnectivityService>();
      final database = ServiceLocator.get<DatabaseService>();

      if (await connectivity.checkConnection() && (forceRefresh || _products.isEmpty)) {
        // Fetch from API
        await _fetchFromApi();
      } else {
        // Load from local database
        await _loadFromDatabase();
      }

      // Load categories
      _categories = await database.getCategories();
      
      _logger.info('Loaded ${_products.length} products, ${_categories.length} categories');
    } catch (e) {
      _logger.error('Error loading products', e);
      _error = 'Failed to load products';
      
      // Try loading from database as fallback
      await _loadFromDatabase();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _fetchFromApi() async {
    final apiClient = ServiceLocator.get<ApiClient>();
    final database = ServiceLocator.get<DatabaseService>();

    final response = await apiClient.get(ApiConfig.products);
    final List<dynamic> data = response.data;

    _products = data.map((json) => Product.fromJson(json)).toList();

    // Cache to local database
    await database.clearProducts();
    await database.insertProducts(_products.map((p) => p.toJson()).toList());

    _logger.info('Products fetched from API and cached');
  }

  Future<void> _loadFromDatabase() async {
    final database = ServiceLocator.get<DatabaseService>();
    final data = await database.getProducts();
    _products = data.map((json) => Product.fromJson(json)).toList();
    _logger.info('Products loaded from local database');
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setCategory(String? category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void clearFilters() {
    _searchQuery = '';
    _selectedCategory = null;
    notifyListeners();
  }

  Product? getProductById(int id) {
    try {
      return _products.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshProducts() async {
    await loadProducts(forceRefresh: true);
  }
}
