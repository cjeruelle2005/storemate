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
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, filePath);
      print('Database path: $path');

      return await openDatabase(
        path,
        version: 2,
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
      );
    } catch (e) {
      print('Database initialization error: $e');
      rethrow;
    }
  }

  Future<void> _createDB(Database db, int version) async {
    try {
      // Products table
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
          supplier TEXT,
          created_at TEXT
        )
      ''');

      // Customers table (utang tracking)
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

      // Sales table
      await db.execute('''
        CREATE TABLE sales(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          invoice_number TEXT NOT NULL,
          customer_id INTEGER,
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

      // Suppliers table
      await db.execute('''
        CREATE TABLE suppliers(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          contact_person TEXT,
          phone TEXT,
          address TEXT,
          created_at TEXT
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

      print('All tables created successfully');
    } catch (e) {
      print('Error creating tables: $e');
      rethrow;
    }
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS suppliers(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            contact_person TEXT,
            phone TEXT,
            address TEXT,
            created_at TEXT
          )
        ''');
        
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
        
        print('Database upgraded to version $newVersion');
      } catch (e) {
        print('Error upgrading database: $e');
      }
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
    String? supplier,
  }) async {
    try {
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
        'supplier': supplier,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('addProduct error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllProducts() async {
    try {
      final db = await database;
      return await db.query('products', orderBy: 'name ASC');
    } catch (e) {
      print('getAllProducts error: $e');
      return [];
    }
  }

  // Alias for getAllProducts (for compatibility)
  Future<List<Map<String, dynamic>>> getAllItems() async {
    return await getAllProducts();
  }

  Future<Map<String, dynamic>?> getProduct(int id) async {
    try {
      final db = await database;
      final result = await db.query(
        'products',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) return result.first;
      return null;
    } catch (e) {
      print('getProduct error: $e');
      return null;
    }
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
    String? supplier,
  }) async {
    try {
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
          'supplier': supplier,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('updateProduct error: $e');
      return 0;
    }
  }

  Future<int> updateStock(int productId, int newStock) async {
    try {
      final db = await database;
      return await db.update(
        'products',
        {'stock': newStock},
        where: 'id = ?',
        whereArgs: [productId],
      );
    } catch (e) {
      print('updateStock error: $e');
      return 0;
    }
  }

  Future<int> deleteProduct(int id) async {
    try {
      final db = await database;
      return await db.delete('products', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('deleteProduct error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getLowStockItems() async {
    try {
      final db = await database;
      return await db.query(
        'products',
        where: 'stock <= reorder_level',
        orderBy: 'stock ASC',
      );
    } catch (e) {
      print('getLowStockItems error: $e');
      return [];
    }
  }

  Future<int> getLowStockCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('''
        SELECT COUNT(*) as count FROM products WHERE stock <= reorder_level
      ''');
      return result.first['count'] as int? ?? 0;
    } catch (e) {
      print('getLowStockCount error: $e');
      return 0;
    }
  }

  Future<int> getTotalProducts() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM products');
      return result.first['count'] as int? ?? 0;
    } catch (e) {
      print('getTotalProducts error: $e');
      return 0;
    }
  }

  // ========== CUSTOMERS (UTANG) ==========

  Future<int> addCustomer(String name, String? phone, {String? address}) async {
    try {
      final db = await database;
      return await db.insert('customers', {
        'name': name,
        'phone': phone,
        'address': address,
        'balance': 0,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('addCustomer error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllCustomers() async {
    try {
      final db = await database;
      return await db.query('customers', orderBy: 'name ASC');
    } catch (e) {
      print('getAllCustomers error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getCustomer(int id) async {
    try {
      final db = await database;
      final result = await db.query(
        'customers',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) return result.first;
      return null;
    } catch (e) {
      print('getCustomer error: $e');
      return null;
    }
  }

  Future<int> addUtang(int customerId, double amount) async {
    try {
      final db = await database;
      final customer = await getCustomer(customerId);
      if (customer == null) return 0;

      double currentBalance = customer['balance'] as double? ?? 0;
      double newBalance = currentBalance + amount;

      return await db.update(
        'customers',
        {'balance': newBalance},
        where: 'id = ?',
        whereArgs: [customerId],
      );
    } catch (e) {
      print('addUtang error: $e');
      return 0;
    }
  }

  Future<int> recordPayment(int customerId, double amount) async {
    try {
      final db = await database;
      final customer = await getCustomer(customerId);
      if (customer == null) return 0;

      double currentBalance = customer['balance'] as double? ?? 0;
      double newBalance = currentBalance - amount;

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
    } catch (e) {
      print('recordPayment error: $e');
      return 0;
    }
  }

  Future<int> deleteCustomer(int id) async {
    try {
      final db = await database;
      return await db.delete('customers', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('deleteCustomer error: $e');
      return 0;
    }
  }

  Future<double> getTotalUtang() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT SUM(balance) as total FROM customers');
      return result.first['total'] as double? ?? 0.0;
    } catch (e) {
      print('getTotalUtang error: $e');
      return 0.0;
    }
  }

  // ========== SALES ==========

  Future<int> insertSale({
    required String invoiceNumber,
    int? customerId,
    required double totalAmount,
    double discount = 0,
    required double finalAmount,
    required String paymentMethod,
    double? amountPaid,
    double? changeAmount,
    double profit = 0,
    String? notes,
  }) async {
    try {
      final db = await database;
      return await db.insert('sales', {
        'invoice_number': invoiceNumber,
        'customer_id': customerId,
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
    } catch (e) {
      print('insertSale error: $e');
      return 0;
    }
  }

  Future<int> insertSaleItem({
    required int saleId,
    required int productId,
    required int quantity,
    required double unitPrice,
    required double totalPrice,
    required double costPrice,
  }) async {
    try {
      final db = await database;
      double profit = (unitPrice - costPrice) * quantity;
      return await db.insert('sale_items', {
        'sale_id': saleId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total_price': totalPrice,
        'cost_price': costPrice,
        'profit': profit,
      });
    } catch (e) {
      print('insertSaleItem error: $e');
      return 0;
    }
  }

  Future<int> updateSaleProfit(int saleId, double profit) async {
    try {
      final db = await database;
      return await db.update(
        'sales',
        {'profit': profit},
        where: 'id = ?',
        whereArgs: [saleId],
      );
    } catch (e) {
      print('updateSaleProfit error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllSales() async {
    try {
      final db = await database;
      return await db.query('sales', orderBy: 'created_at DESC');
    } catch (e) {
      print('getAllSales error: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> getSale(int id) async {
    try {
      final db = await database;
      final result = await db.query(
        'sales',
        where: 'id = ?',
        whereArgs: [id],
      );
      if (result.isNotEmpty) return result.first;
      return null;
    } catch (e) {
      print('getSale error: $e');
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> getSaleItems(int saleId) async {
    try {
      final db = await database;
      return await db.query(
        'sale_items',
        where: 'sale_id = ?',
        whereArgs: [saleId],
      );
    } catch (e) {
      print('getSaleItems error: $e');
      return [];
    }
  }

  Future<double> getTodaySales() async {
    try {
      final db = await database;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final result = await db.rawQuery('''
        SELECT SUM(final_amount) as total FROM sales WHERE date(created_at) = date(?)
      ''', [today]);
      return result.first['total'] as double? ?? 0.0;
    } catch (e) {
      print('getTodaySales error: $e');
      return 0.0;
    }
  }

  Future<double> getTodayProfit() async {
    try {
      final db = await database;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final result = await db.rawQuery('''
        SELECT SUM(profit) as total FROM sales WHERE date(created_at) = date(?)
      ''', [today]);
      return result.first['total'] as double? ?? 0.0;
    } catch (e) {
      print('getTodayProfit error: $e');
      return 0.0;
    }
  }

  Future<int> getTodayTransactions() async {
    try {
      final db = await database;
      final today = DateTime.now().toIso8601String().substring(0, 10);
      final result = await db.rawQuery('''
        SELECT COUNT(*) as count FROM sales WHERE date(created_at) = date(?)
      ''', [today]);
      return result.first['count'] as int? ?? 0;
    } catch (e) {
      print('getTodayTransactions error: $e');
      return 0;
    }
  }

  Future<double> getWeeklySales() async {
    try {
      final db = await database;
      final weekAgo = DateTime.now().subtract(const Duration(days: 7)).toIso8601String().substring(0, 10);
      final result = await db.rawQuery('''
        SELECT SUM(final_amount) as total FROM sales WHERE date(created_at) >= date(?)
      ''', [weekAgo]);
      return result.first['total'] as double? ?? 0.0;
    } catch (e) {
      print('getWeeklySales error: $e');
      return 0.0;
    }
  }

  Future<List<Map<String, dynamic>>> getWeeklySalesData() async {
    try {
      final db = await database;
      final result = await db.rawQuery('''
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
      return result;
    } catch (e) {
      print('getWeeklySalesData error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getBestSellers({int limit = 5}) async {
    try {
      final db = await database;
      final result = await db.rawQuery('''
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
      return result;
    } catch (e) {
      print('getBestSellers error: $e');
      return [];
    }
  }

  // ========== SUPPLIERS ==========

  Future<int> addSupplier({
    required String name,
    String? contactPerson,
    String? phone,
    String? address,
  }) async {
    try {
      final db = await database;
      return await db.insert('suppliers', {
        'name': name,
        'contact_person': contactPerson,
        'phone': phone,
        'address': address,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('addSupplier error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllSuppliers() async {
    try {
      final db = await database;
      return await db.query('suppliers', orderBy: 'name ASC');
    } catch (e) {
      print('getAllSuppliers error: $e');
      return [];
    }
  }

  Future<int> updateSupplier({
    required int id,
    required String name,
    String? contactPerson,
    String? phone,
    String? address,
  }) async {
    try {
      final db = await database;
      return await db.update(
        'suppliers',
        {
          'name': name,
          'contact_person': contactPerson,
          'phone': phone,
          'address': address,
        },
        where: 'id = ?',
        whereArgs: [id],
      );
    } catch (e) {
      print('updateSupplier error: $e');
      return 0;
    }
  }

  Future<int> deleteSupplier(int id) async {
    try {
      final db = await database;
      return await db.delete('suppliers', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('deleteSupplier error: $e');
      return 0;
    }
  }

  // ========== EXPENSES ==========

  Future<int> addExpense({
    required String category,
    required double amount,
    required DateTime date,
    String? notes,
  }) async {
    try {
      final db = await database;
      return await db.insert('expenses', {
        'category': category,
        'amount': amount,
        'date': date.toIso8601String().substring(0, 10),
        'notes': notes,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      print('addExpense error: $e');
      return 0;
    }
  }

  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    try {
      final db = await database;
      return await db.query('expenses', orderBy: 'date DESC');
    } catch (e) {
      print('getAllExpenses error: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getExpensesByMonth(int year, int month) async {
    try {
      final db = await database;
      String monthStr = month.toString().padLeft(2, '0');
      return await db.query(
        'expenses',
        where: 'date LIKE ?',
        whereArgs: ['$year-$monthStr-%'],
        orderBy: 'date ASC',
      );
    } catch (e) {
      print('getExpensesByMonth error: $e');
      return [];
    }
  }

  Future<double> getTotalExpensesForMonth(int year, int month) async {
    try {
      final db = await database;
      String monthStr = month.toString().padLeft(2, '0');
      final result = await db.rawQuery('''
        SELECT SUM(amount) as total FROM expenses WHERE date LIKE ?
      ''', ['$year-$monthStr-%']);
      return result.first['total'] as double? ?? 0.0;
    } catch (e) {
      print('getTotalExpensesForMonth error: $e');
      return 0.0;
    }
  }

  Future<int> deleteExpense(int id) async {
    try {
      final db = await database;
      return await db.delete('expenses', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      print('deleteExpense error: $e');
      return 0;
    }
  }

  // ========== BACKUP ==========

  Future<String> getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'tinderoos.db');
  }

  Future<void> clearAllData() async {
    try {
      final db = await database;
      await db.delete('products');
      await db.delete('customers');
      await db.delete('sales');
      await db.delete('sale_items');
      await db.delete('suppliers');
      await db.delete('expenses');
      
      // Reset auto-increment
      await db.rawQuery('DELETE FROM sqlite_sequence');
      print('All data cleared');
    } catch (e) {
      print('clearAllData error: $e');
      rethrow;
    }
  }

  // ========== DEBUG ==========

  Future<void> debugPrintSales() async {
    final db = await database;
    final result = await db.query('sales');
    print('=== SALES COUNT: ${result.length} ===');
    for (var sale in result) {
      print('Sale: ${sale['invoice_number']} - ${sale['final_amount']} - ${sale['created_at']}');
    }
  }
}