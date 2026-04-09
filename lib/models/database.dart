import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('tinderoos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Products table (no supplier)
    await db.execute('''
      CREATE TABLE products(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        barcode TEXT,
        category TEXT,
        brand TEXT,
        cost_price REAL DEFAULT 0,
        selling_price REAL DEFAULT 0,
        stock INTEGER DEFAULT 0,
        reorder_level INTEGER DEFAULT 5,
        unit TEXT DEFAULT 'piece',
        created_at TEXT
      )
    ''');

    // Customers table
    await db.execute('''
      CREATE TABLE customers(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        balance REAL DEFAULT 0,
        last_payment_date TEXT,
        last_payment_amount REAL,
        created_at TEXT
      )
    ''');

    // Sales table (with customer_name and description)
    await db.execute('''
      CREATE TABLE sales(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_number TEXT NOT NULL,
        customer_id INTEGER,
        customer_name TEXT,
        description TEXT,
        total_amount REAL NOT NULL,
        discount REAL DEFAULT 0,
        final_amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        amount_paid REAL,
        change_amount REAL,
        profit REAL DEFAULT 0,
        notes TEXT,
        created_at TEXT,
        FOREIGN KEY(customer_id) REFERENCES customers(id) ON DELETE SET NULL
      )
    ''');

    // Sale items table
    await db.execute('''
      CREATE TABLE sale_items(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        total_price REAL NOT NULL,
        cost_price REAL NOT NULL,
        profit REAL,
        FOREIGN KEY(sale_id) REFERENCES sales(id) ON DELETE CASCADE,
        FOREIGN KEY(product_id) REFERENCES products(id)
      )
    ''');

    // Expenses table
    await db.execute('''
      CREATE TABLE expenses(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT
      )
    ''');

    // Restock history table
    await db.execute('''
      CREATE TABLE restock_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        date TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS expenses(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          category TEXT NOT NULL,
          amount REAL NOT NULL,
          date TEXT NOT NULL,
          notes TEXT,
          created_at TEXT
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS restock_history(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          product_id INTEGER NOT NULL,
          quantity INTEGER NOT NULL,
          date TEXT NOT NULL,
          notes TEXT,
          FOREIGN KEY(product_id) REFERENCES products(id) ON DELETE CASCADE
        )
      ''');
      await db.execute('ALTER TABLE sales ADD COLUMN customer_name TEXT');
      await db.execute('ALTER TABLE sales ADD COLUMN description TEXT');
    }
  }

  // ========== PRODUCTS ==========
  Future<int> addProduct({
    required String name,
    String? barcode,
    String? category,
    String? brand,
    double costPrice = 0,
    double sellingPrice = 0,
    int stock = 0,
    int reorderLevel = 5,
    String unit = 'piece',
  }) async {
    final db = await database;
    return await db.insert('products', {
      'name': name,
      'barcode': barcode,
      'category': category,
      'brand': brand,
      'cost_price': costPrice,
      'selling_price': sellingPrice,
      'stock': stock,
      'reorder_level': reorderLevel,
      'unit': unit,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getAllProducts() async {
    final db = await database;
    return await db.query('products', orderBy: 'name ASC');
  }

  Future<Map<String, dynamic>?> getProduct(int id) async {
    final db = await database;
    final result = await db.query('products', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> updateProduct({
    required int id,
    required String name,
    String? barcode,
    String? category,
    String? brand,
    double costPrice = 0,
    double sellingPrice = 0,
    int stock = 0,
    int reorderLevel = 5,
    String unit = 'piece',
  }) async {
    final db = await database;
    return await db.update(
      'products',
      {
        'name': name,
        'barcode': barcode,
        'category': category,
        'brand': brand,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'stock': stock,
        'reorder_level': reorderLevel,
        'unit': unit,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateStock(int productId, int newStock) async {
    final db = await database;
    return await db.update('products', {'stock': newStock}, where: 'id = ?', whereArgs: [productId]);
  }

  Future<int> deleteProduct(int id) async {
    final db = await database;
    return await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> getLowStockItems() async {
    final db = await database;
    return await db.query('products', where: 'stock <= reorder_level', orderBy: 'stock ASC');
  }

  Future<int> getLowStockCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM products WHERE stock <= reorder_level');
    return result.first['count'] as int? ?? 0;
  }

  Future<int> getTotalProducts() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM products');
    return result.first['count'] as int? ?? 0;
  }

  // ========== RESTOCK HISTORY ==========
  Future<int> addRestock(int productId, int quantity, {String? notes}) async {
    final db = await database;
    return await db.insert('restock_history', {
      'product_id': productId,
      'quantity': quantity,
      'date': DateTime.now().toIso8601String(),
      'notes': notes,
    });
  }

  Future<List<Map<String, dynamic>>> getRestockHistory(int productId) async {
    final db = await database;
    return await db.query(
      'restock_history',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'date DESC',
    );
  }

  // ========== CUSTOMERS ==========
  Future<int> addCustomer(String name, String? phone, {String? address}) async {
    final db = await database;
    return await db.insert('customers', {
      'name': name,
      'phone': phone,
      'address': address,
      'balance': 0,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getAllCustomers() async {
    final db = await database;
    return await db.query('customers', orderBy: 'name ASC');
  }

  Future<Map<String, dynamic>?> getCustomer(int id) async {
    final db = await database;
    final result = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<int> addUtang(int customerId, double amount) async {
    final db = await database;
    final customer = await getCustomer(customerId);
    if (customer == null) return 0;
    final newBalance = (customer['balance'] as double) + amount;
    return await db.update('customers', {'balance': newBalance}, where: 'id = ?', whereArgs: [customerId]);
  }

  Future<int> recordPayment(int customerId, double amount) async {
    final db = await database;
    final customer = await getCustomer(customerId);
    if (customer == null) return 0;
    final newBalance = (customer['balance'] as double) - amount;
    return await db.update(
      'customers',
      {
        'balance': newBalance,
        'last_payment_date': DateTime.now().toIso8601String(),
        'last_payment_amount': amount,
      },
      where: 'id = ?',
      whereArgs: [customerId],
    );
  }

  Future<int> deleteCustomer(int id) async {
    final db = await database;
    return await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  Future<double> getTotalUtang() async {
    final db = await database;
    final result = await db.rawQuery('SELECT SUM(balance) as total FROM customers');
    return result.first['total'] as double? ?? 0.0;
  }

  // ========== SALES ==========
  Future<int> insertSale({
    required String invoiceNumber,
    int? customerId,
    String? customerName,
    String? description,
    required double totalAmount,
    double discount = 0,
    required double finalAmount,
    required String paymentMethod,
    double? amountPaid,
    double? changeAmount,
    double profit = 0,
    String? notes,
  }) async {
    final db = await database;
    return await db.insert('sales', {
      'invoice_number': invoiceNumber,
      'customer_id': customerId,
      'customer_name': customerName,
      'description': description,
      'total_amount': totalAmount,
      'discount': discount,
      'final_amount': finalAmount,
      'payment_method': paymentMethod,
      'amount_paid': amountPaid,
      'change_amount': changeAmount,
      'profit': profit,
      'notes': notes,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<int> insertSaleItem({
    required int saleId,
    required int productId,
    required int quantity,
    required double unitPrice,
    required double totalPrice,
    required double costPrice,
  }) async {
    final db = await database;
    final profit = (unitPrice - costPrice) * quantity;
    return await db.insert('sale_items', {
      'sale_id': saleId,
      'product_id': productId,
      'quantity': quantity,
      'unit_price': unitPrice,
      'total_price': totalPrice,
      'cost_price': costPrice,
      'profit': profit,
    });
  }

  Future<int> updateSaleProfit(int saleId, double profit) async {
    final db = await database;
    return await db.update('sales', {'profit': profit}, where: 'id = ?', whereArgs: [saleId]);
  }

  Future<List<Map<String, dynamic>>> getAllSales() async {
    final db = await database;
    return await db.query('sales', orderBy: 'created_at DESC');
  }

  Future<Map<String, dynamic>?> getSale(int id) async {
    final db = await database;
    final result = await db.query('sales', where: 'id = ?', whereArgs: [id]);
    return result.isNotEmpty ? result.first : null;
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    final db = await database;
    return await db.query('sale_items', where: 'sale_id = ?', whereArgs: [saleId]);
  }

  Future<double> getTodaySales() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      'SELECT SUM(final_amount) as total FROM sales WHERE date(created_at) = date(?)',
      [today],
    );
    return result.first['total'] as double? ?? 0.0;
  }

  Future<double> getTodayProfit() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      'SELECT SUM(profit) as total FROM sales WHERE date(created_at) = date(?)',
      [today],
    );
    return result.first['total'] as double? ?? 0.0;
  }

  Future<int> getTodayTransactions() async {
    final db = await database;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM sales WHERE date(created_at) = date(?)',
      [today],
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<double> getWeeklySales() async {
    final db = await database;
    final weekAgo = DateTime.now().subtract(const Duration(days: 7)).toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      'SELECT SUM(final_amount) as total FROM sales WHERE date(created_at) >= date(?)',
      [weekAgo],
    );
    return result.first['total'] as double? ?? 0.0;
  }

  Future<List<Map<String, dynamic>>> getWeeklySalesData() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT 
        strftime('%w', created_at) as day_num,
        CASE cast(strftime('%w', created_at) as integer)
          WHEN 0 THEN 'Sun'
          WHEN 1 THEN 'Mon'
          WHEN 2 THEN 'Tue'
          WHEN 3 THEN 'Wed'
          WHEN 4 THEN 'Thu'
          WHEN 5 THEN 'Fri'
          WHEN 6 THEN 'Sat'
        END as day,
        COALESCE(SUM(final_amount), 0) as total
      FROM sales
      WHERE date(created_at) >= date('now', '-7 days')
      GROUP BY day_num
      ORDER BY day_num
    ''');
  }

  Future<List<Map<String, dynamic>>> getBestSellers({int limit = 5}) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT 
        p.id,
        p.name,
        COALESCE(SUM(si.quantity), 0) as quantity_sold,
        COALESCE(SUM(si.total_price), 0) as total_sales
      FROM products p
      LEFT JOIN sale_items si ON p.id = si.product_id
      LEFT JOIN sales s ON si.sale_id = s.id
      WHERE s.created_at IS NULL OR date(s.created_at) >= date('now', '-30 days')
      GROUP BY p.id
      ORDER BY quantity_sold DESC
      LIMIT ?
    ''', [limit]);
  }

  // ========== EXPENSES ==========
  Future<int> addExpense({
    required String category,
    required double amount,
    required DateTime date,
    String? notes,
  }) async {
    final db = await database;
    return await db.insert('expenses', {
      'category': category,
      'amount': amount,
      'date': date.toIso8601String().substring(0, 10),
      'notes': notes,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    final db = await database;
    return await db.query('expenses', orderBy: 'date DESC');
  }

  Future<int> deleteExpense(int id) async {
    final db = await database;
    return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  // ========== BACKUP ==========
  Future<String> getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'tinderoos.db');
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('products');
    await db.delete('customers');
    await db.delete('sales');
    await db.delete('sale_items');
    await db.delete('expenses');
    await db.delete('restock_history');
    await db.rawQuery('DELETE FROM sqlite_sequence');
  }
}