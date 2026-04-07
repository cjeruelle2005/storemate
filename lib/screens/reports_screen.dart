import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class ReportsScreen extends StatefulWidget {
  final String language;

  const ReportsScreen({super.key, required this.language});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _sales = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _customers = [];
  bool _isLoading = true;
  String _selectedPeriod = 'week';
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Load sales data
      final allSales = await _db.getAllSales();
      print('Reports: Found ${allSales.length} sales');
      
      // Load products
      final allProducts = await _db.getAllProducts();
      print('Reports: Found ${allProducts.length} products');
      
      // Load customers
      final allCustomers = await _db.getAllCustomers();
      print('Reports: Found ${allCustomers.length} customers');
      
      // Filter sales by period
      final now = DateTime.now();
      List<Map<String, dynamic>> filteredSales = [];
      
      for (var sale in allSales) {
        final saleDate = DateTime.parse(sale['created_at']);
        bool include = false;
        
        if (_selectedPeriod == 'week') {
          final weekAgo = now.subtract(const Duration(days: 7));
          include = saleDate.isAfter(weekAgo);
        } else if (_selectedPeriod == 'month') {
          final monthAgo = now.subtract(const Duration(days: 30));
          include = saleDate.isAfter(monthAgo);
        } else {
          include = true;
        }
        
        if (include) {
          filteredSales.add(sale);
        }
      }
      
      setState(() {
        _sales = filteredSales;
        _products = allProducts;
        _customers = allCustomers;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading reports: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  String _getText(String en, String tl) {
    return widget.language == 'en' ? en : tl;
  }

  String _formatPeso(double amount) {
    return NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);
  }

  double get _totalSales {
    return _sales.fold(0, (sum, item) => sum + (item['final_amount'] as double? ?? 0));
  }

  double get _totalProfit {
    return _sales.fold(0, (sum, item) => sum + (item['profit'] as double? ?? 0));
  }

  int get _totalTransactions {
    return _sales.length;
  }

  double get _totalUtang {
    return _customers.fold(0, (sum, item) => sum + (item['balance'] as double? ?? 0));
  }

  int get _lowStockCount {
    return _products.where((p) => (p['stock'] as int? ?? 0) <= (p['reorder_level'] as int? ?? 5)).length;
  }

  // Get daily sales grouped by date
  Map<String, Map<String, dynamic>> get _dailyDataMap {
    final Map<String, Map<String, dynamic>> map = {};
    
    for (var sale in _sales) {
      final date = sale['created_at'].toString().substring(0, 10);
      final amount = sale['final_amount'] as double? ?? 0;
      final profit = sale['profit'] as double? ?? 0;
      
      if (!map.containsKey(date)) {
        map[date] = {
          'sales': 0.0,
          'profit': 0.0,
          'count': 0,
        };
      }
      map[date]!['sales'] = (map[date]!['sales'] as double) + amount;
      map[date]!['profit'] = (map[date]!['profit'] as double) + profit;
      map[date]!['count'] = (map[date]!['count'] as int) + 1;
    }
    
    // Sort by date descending
    final sortedKeys = map.keys.toList()..sort((a, b) => b.compareTo(a));
    final sortedMap = <String, Map<String, dynamic>>{};
    for (var key in sortedKeys) {
      sortedMap[key] = map[key]!;
    }
    return sortedMap;
  }

  @override
  Widget build(BuildContext context) {
    final dailyData = _dailyDataMap;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: Text(_getText('Reports', 'Ulat')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadData,
                tooltip: _getText('Refresh', 'I-refresh'),
              ),
            ],
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Period Filter
                Row(
                  children: [
                    _buildPeriodButton('week', _getText('This Week', 'Ngayong Linggo')),
                    const SizedBox(width: 8),
                    _buildPeriodButton('month', _getText('This Month', 'Ngayong Buwan')),
                    const SizedBox(width: 8),
                    _buildPeriodButton('all', _getText('All Time', 'Lahat')),
                  ],
                ),
                const SizedBox(height: 16),

                if (_errorMessage.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.error, color: Colors.red[700], size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage,
                            style: TextStyle(color: Colors.red[900], fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (_isLoading)
                  const Center(child: CircularProgressIndicator())
                else if (_sales.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        children: [
                          Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(
                            _getText('No sales data found.', 'Walang nakitang benta.'),
                            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _getText('Go to POS and complete a sale first.', 'Pumunta sa POS at magbenta muna.'),
                            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Summary Cards Row 1
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Total Sales', 'Kabuuang Benta'),
                          value: _formatPeso(_totalSales),
                          icon: Icons.receipt,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Total Profit', 'Kabuuang Kita'),
                          value: _formatPeso(_totalProfit),
                          icon: Icons.trending_up,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Summary Cards Row 2
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Transactions', 'Transaksyon'),
                          value: _totalTransactions.toString(),
                          icon: Icons.receipt_long,
                          color: Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Total Utang', 'Kabuuang Utang'),
                          value: _formatPeso(_totalUtang),
                          icon: Icons.people,
                          color: Colors.red,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Summary Cards Row 3
                  Row(
                    children: [
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Low Stock Items', 'Konti na lang'),
                          value: _lowStockCount.toString(),
                          icon: Icons.warning,
                          color: Colors.amber,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildSummaryCard(
                          title: _getText('Total Products', 'Kabuuang Produkto'),
                          value: _products.length.toString(),
                          icon: Icons.inventory,
                          color: Colors.purple,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Sales Breakdown Section
                  Text(
                    _getText('Sales Breakdown', 'Paghiwa-hiwalay ng Benta'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  ...dailyData.entries.map((entry) {
                    final date = entry.key;
                    final data = entry.value;
                    final salesAmount = data['sales'] as double;
                    final profitAmount = data['profit'] as double;
                    final transactionCount = data['count'] as int;
                    final dateObj = DateTime.parse(date);
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.green[100],
                          child: Text(
                            DateFormat('dd').format(dateObj),
                            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green[700]),
                          ),
                        ),
                        title: Text(
                          DateFormat('EEEE, MMM dd, yyyy').format(dateObj),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        subtitle: Row(
                          children: [
                            Icon(Icons.receipt, size: 14, color: Colors.blue),
                            const SizedBox(width: 4),
                            Text(_formatPeso(salesAmount)),
                            const SizedBox(width: 12),
                            Icon(Icons.trending_up, size: 14, color: Colors.green),
                            const SizedBox(width: 4),
                            Text(_formatPeso(profitAmount)),
                            const SizedBox(width: 12),
                            Icon(Icons.receipt_long, size: 14, color: Colors.orange),
                            const SizedBox(width: 4),
                            Text('$transactionCount'),
                          ],
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildInfoRow(
                                  _getText('Total Sales', 'Kabuuang Benta'),
                                  _formatPeso(salesAmount),
                                  Colors.blue,
                                ),
                                const SizedBox(height: 8),
                                _buildInfoRow(
                                  _getText('Total Profit', 'Kabuuang Kita'),
                                  _formatPeso(profitAmount),
                                  Colors.green,
                                ),
                                const SizedBox(height: 8),
                                _buildInfoRow(
                                  _getText('Number of Transactions', 'Bilang ng Transaksyon'),
                                  transactionCount.toString(),
                                  Colors.orange,
                                ),
                                const SizedBox(height: 8),
                                _buildInfoRow(
                                  _getText('Average per Transaction', 'Average bawat Transaksyon'),
                                  _formatPeso(salesAmount / transactionCount),
                                  Colors.purple,
                                ),
                                if (salesAmount > 0)
                                  const SizedBox(height: 8),
                                if (salesAmount > 0)
                                  _buildInfoRow(
                                    _getText('Profit Margin', 'Margin ng Kita'),
                                    '${((profitAmount / salesAmount) * 100).toStringAsFixed(1)}%',
                                    Colors.green,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 24),

                  // Inventory Status Section
                  Text(
                    _getText('Inventory Status', 'Katayuan ng Imbentaryo'),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),

                  if (_products.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          _getText('No products found', 'Walang nakitang produkto'),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    )
                  else
                    ..._products.take(10).map((product) {
                      final stock = product['stock'] as int? ?? 0;
                      final reorderLevel = product['reorder_level'] as int? ?? 5;
                      final isLowStock = stock <= reorderLevel;
                      final sellingPrice = product['selling_price'] as double? ?? 0;
                      final costPrice = product['cost_price'] as double? ?? 0;
                      final profit = sellingPrice - costPrice;
                      
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isLowStock ? Colors.red[100] : Colors.green[100],
                            child: Icon(
                              Icons.inventory,
                              color: isLowStock ? Colors.red : Colors.green,
                              size: 20,
                            ),
                          ),
                          title: Text(product['name']),
                          subtitle: Text(
                            '${_getText('Stock', 'Stock')}: $stock | ${_getText('Reorder at', 'Order sa')}: $reorderLevel',
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                _formatPeso(sellingPrice),
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                '${_getText('Profit', 'Kita')}: ${_formatPeso(profit)}',
                                style: TextStyle(fontSize: 11, color: profit >= 0 ? Colors.green : Colors.red),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),

                  const SizedBox(height: 80),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodButton(String period, String label) {
    final isSelected = _selectedPeriod == period;
    return Expanded(
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            _selectedPeriod = period;
            _loadData();
          });
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: isSelected ? Colors.green : Colors.grey[200],
          foregroundColor: isSelected ? Colors.white : Colors.grey[700],
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        ),
        child: Text(label),
      ),
    );
  }

  Widget _buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.grey[600]),
        ),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }
}