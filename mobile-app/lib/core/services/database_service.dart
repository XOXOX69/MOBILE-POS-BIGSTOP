import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../utils/logger.dart';

class DatabaseService {
  final _logger = AppLogger('DatabaseService');
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<void> init() async {
    _database = await _initDatabase();
    _logger.info('Database initialized');
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'pos_mobile.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    _logger.info('Creating database tables...');

    // Products table
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        price REAL NOT NULL,
        sku TEXT UNIQUE NOT NULL,
        stock INTEGER DEFAULT 0,
        category TEXT,
        imageUrl TEXT,
        isActive INTEGER DEFAULT 1,
        createdAt TEXT,
        updatedAt TEXT,
        syncedAt TEXT
      )
    ''');

    // Cart items table
    await db.execute('''
      CREATE TABLE cart_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        productId INTEGER NOT NULL,
        quantity INTEGER NOT NULL DEFAULT 1,
        price REAL NOT NULL,
        addedAt TEXT NOT NULL,
        FOREIGN KEY (productId) REFERENCES products(id)
      )
    ''');

    // Offline transactions table (for sync when online)
    await db.execute('''
      CREATE TABLE offline_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        localId TEXT UNIQUE NOT NULL,
        serverId INTEGER,
        items TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        taxAmount REAL NOT NULL,
        paymentMethod TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'PENDING',
        createdAt TEXT NOT NULL,
        syncedAt TEXT,
        syncError TEXT
      )
    ''');

    // User session table
    await db.execute('''
      CREATE TABLE user_session (
        id INTEGER PRIMARY KEY,
        email TEXT NOT NULL,
        name TEXT,
        role TEXT NOT NULL,
        createdAt TEXT
      )
    ''');

    // Create indexes
    await db.execute('CREATE INDEX idx_products_sku ON products(sku)');
    await db.execute('CREATE INDEX idx_products_category ON products(category)');
    await db.execute('CREATE INDEX idx_offline_tx_status ON offline_transactions(status)');

    _logger.info('Database tables created');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    _logger.info('Upgrading database from $oldVersion to $newVersion');
    // Add migration logic here for future versions
  }

  // Product methods
  Future<void> insertProduct(Map<String, dynamic> product) async {
    final db = await database;
    await db.insert(
      'products',
      {
        ...product,
        'syncedAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertProducts(List<Map<String, dynamic>> products) async {
    final db = await database;
    final batch = db.batch();
    
    for (final product in products) {
      batch.insert(
        'products',
        {
          ...product,
          'syncedAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    
    await batch.commit(noResult: true);
    _logger.debug('Inserted ${products.length} products');
  }

  Future<List<Map<String, dynamic>>> getProducts({
    String? search,
    String? category,
    int? limit,
    int? offset,
  }) async {
    final db = await database;
    
    String whereClause = 'isActive = 1';
    List<dynamic> whereArgs = [];

    if (search != null && search.isNotEmpty) {
      whereClause += ' AND (name LIKE ? OR sku LIKE ?)';
      whereArgs.addAll(['%$search%', '%$search%']);
    }

    if (category != null && category.isNotEmpty) {
      whereClause += ' AND category = ?';
      whereArgs.add(category);
    }

    return db.query(
      'products',
      where: whereClause,
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'name ASC',
      limit: limit,
      offset: offset,
    );
  }

  Future<Map<String, dynamic>?> getProductById(int id) async {
    final db = await database;
    final results = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<List<String>> getCategories() async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT DISTINCT category FROM products WHERE category IS NOT NULL AND isActive = 1 ORDER BY category',
    );
    return results.map((r) => r['category'] as String).toList();
  }

  Future<void> clearProducts() async {
    final db = await database;
    await db.delete('products');
  }

  // Cart methods
  Future<void> addToCart(int productId, double price, {int quantity = 1}) async {
    final db = await database;
    
    // Check if already in cart
    final existing = await db.query(
      'cart_items',
      where: 'productId = ?',
      whereArgs: [productId],
    );

    if (existing.isNotEmpty) {
      // Update quantity
      await db.update(
        'cart_items',
        {'quantity': (existing.first['quantity'] as int) + quantity},
        where: 'productId = ?',
        whereArgs: [productId],
      );
    } else {
      // Insert new
      await db.insert('cart_items', {
        'productId': productId,
        'quantity': quantity,
        'price': price,
        'addedAt': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> updateCartItemQuantity(int productId, int quantity) async {
    final db = await database;
    if (quantity <= 0) {
      await db.delete('cart_items', where: 'productId = ?', whereArgs: [productId]);
    } else {
      await db.update(
        'cart_items',
        {'quantity': quantity},
        where: 'productId = ?',
        whereArgs: [productId],
      );
    }
  }

  Future<void> removeFromCart(int productId) async {
    final db = await database;
    await db.delete('cart_items', where: 'productId = ?', whereArgs: [productId]);
  }

  Future<List<Map<String, dynamic>>> getCartItems() async {
    final db = await database;
    return db.rawQuery('''
      SELECT 
        c.id,
        c.productId,
        c.quantity,
        c.price,
        c.addedAt,
        p.name,
        p.sku,
        p.imageUrl,
        p.stock
      FROM cart_items c
      JOIN products p ON c.productId = p.id
      ORDER BY c.addedAt DESC
    ''');
  }

  Future<int> getCartItemCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(quantity) as count FROM cart_items');
    return (result.first['count'] as int?) ?? 0;
  }

  Future<void> clearCart() async {
    final db = await database;
    await db.delete('cart_items');
  }

  // Offline transaction methods
  Future<void> saveOfflineTransaction(Map<String, dynamic> transaction) async {
    final db = await database;
    await db.insert('offline_transactions', transaction);
    _logger.info('Saved offline transaction: ${transaction['localId']}');
  }

  Future<List<Map<String, dynamic>>> getPendingTransactions() async {
    final db = await database;
    return db.query(
      'offline_transactions',
      where: "status = 'PENDING'",
      orderBy: 'createdAt ASC',
    );
  }

  Future<void> markTransactionSynced(String localId, int serverId) async {
    final db = await database;
    await db.update(
      'offline_transactions',
      {
        'serverId': serverId,
        'status': 'SYNCED',
        'syncedAt': DateTime.now().toIso8601String(),
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  Future<void> markTransactionFailed(String localId, String error) async {
    final db = await database;
    await db.update(
      'offline_transactions',
      {
        'status': 'FAILED',
        'syncError': error,
      },
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  Future<int> getPendingTransactionCount() async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM offline_transactions WHERE status = 'PENDING'"
    );
    return (result.first['count'] as int?) ?? 0;
  }

  // Utility methods
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _logger.info('Database closed');
    }
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('cart_items');
    await db.delete('products');
    await db.delete('offline_transactions');
    await db.delete('user_session');
    _logger.info('All database tables cleared');
  }
}
