import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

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
  bool _isLoading = true;
  String _selectedPeriod = 'week'; // week, month, all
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
      final allSales = await _db.getAllSales();
      final allProducts = await _db.getAllProducts();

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
        if (include) filteredSales.add(sale);
      }

      setState(() {
        _sales = filteredSales;
        _products = allProducts;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;

  double get _totalSales => _sales.fold(0, (sum, s) => sum + (s['final_amount'] as double? ?? 0));
  double get _totalProfit => _sales.fold(0, (sum, s) => sum + (s['profit'] as double? ?? 0));
  int get _totalTransactions => _sales.length;
  int get _lowStockCount => _products.where((p) => (p['stock'] as int) <= (p['reorder_level'] as int)).length;

  // Daily breakdown map: date -> {sales, profit, count}
  Map<String, Map<String, dynamic>> get _dailyData {
    final Map<String, Map<String, dynamic>> map = {};
    for (var sale in _sales) {
      final date = sale['created_at'].toString().substring(0, 10);
      final amount = sale['final_amount'] as double? ?? 0;
      final profit = sale['profit'] as double? ?? 0;
      if (!map.containsKey(date)) {
        map[date] = {'sales': 0.0, 'profit': 0.0, 'count': 0};
      }
      map[date]!['sales'] = (map[date]!['sales'] as double) + amount;
      map[date]!['profit'] = (map[date]!['profit'] as double) + profit;
      map[date]!['count'] = (map[date]!['count'] as int) + 1;
    }
    // Sort descending
    final sortedKeys = map.keys.toList()..sort((a,b) => b.compareTo(a));
    final sorted = <String, Map<String, dynamic>>{};
    for (var k in sortedKeys) sorted[k] = map[k]!;
    return sorted;
  }

  @override
  Widget build(BuildContext context) {
    final dailyData = _dailyData;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Reports', 'Ulat')),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: _getText('Refresh', 'I-refresh'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Period filter chips
                  Row(
                    children: [
                      _buildPeriodChip('week', _getText('This Week', 'Ngayong Linggo')),
                      const SizedBox(width: 8),
                      _buildPeriodChip('month', _getText('This Month', 'Ngayong Buwan')),
                      const SizedBox(width: 8),
                      _buildPeriodChip('all', _getText('All Time', 'Lahat')),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (_errorMessage.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(8)),
                      child: Text(_errorMessage, style: TextStyle(color: Colors.red[900])),
                    ),

                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    // Summary cards
                    Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: _buildSummaryItem(_getText('Total Sales', 'Kabuuang Benta'), formatPeso(_totalSales), Colors.blue)),
                                Expanded(child: _buildSummaryItem(_getText('Total Profit', 'Kabuuang Kita'), formatPeso(_totalProfit), Colors.green)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(child: _buildSummaryItem(_getText('Transactions', 'Transaksyon'), _totalTransactions.toString(), Colors.orange)),
                                Expanded(child: _buildSummaryItem(_getText('Low Stock', 'Konti na lang'), _lowStockCount.toString(), Colors.red)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Sales breakdown
                    Text(_getText('Sales Breakdown', 'Paghiwa-hiwalay ng Benta'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    if (dailyData.isEmpty)
                      Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(_getText('No sales data for this period', 'Walang benta sa panahong ito')))),
                    ...dailyData.entries.map((entry) {
                      final date = entry.key;
                      final data = entry.value;
                      final salesAmount = data['sales'] as double;
                      final profitAmount = data['profit'] as double;
                      final count = data['count'] as int;
                      final dateObj = DateTime.parse(date);
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.green[100],
                            child: Text(DateFormat('dd').format(dateObj), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          title: Text(DateFormat('EEEE, MMM dd, yyyy').format(dateObj)),
                          subtitle: Row(
                            children: [
                              Icon(Icons.receipt, size: 14, color: Colors.blue),
                              const SizedBox(width: 4),
                              Text(formatPeso(salesAmount)),
                              const SizedBox(width: 12),
                              Icon(Icons.trending_up, size: 14, color: Colors.green),
                              const SizedBox(width: 4),
                              Text(formatPeso(profitAmount)),
                              const SizedBox(width: 12),
                              Icon(Icons.receipt_long, size: 14, color: Colors.orange),
                              const SizedBox(width: 4),
                              Text('$count'),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  _buildInfoRow(_getText('Total Sales', 'Kabuuang Benta'), formatPeso(salesAmount), Colors.blue),
                                  const SizedBox(height: 8),
                                  _buildInfoRow(_getText('Total Profit', 'Kabuuang Kita'), formatPeso(profitAmount), Colors.green),
                                  const SizedBox(height: 8),
                                  _buildInfoRow(_getText('Transactions', 'Transaksyon'), count.toString(), Colors.orange),
                                  if (salesAmount > 0) ...[
                                    const SizedBox(height: 8),
                                    _buildInfoRow(_getText('Profit Margin', 'Margin ng Kita'), '${((profitAmount / salesAmount) * 100).toStringAsFixed(1)}%', Colors.green),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),

                    const SizedBox(height: 24),

                    // Inventory status (low stock)
                    Text(_getText('Low Stock Items', 'Konti na lang'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_products.where((p) => (p['stock'] as int) <= (p['reorder_level'] as int)).isEmpty)
                      Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(_getText('No low stock items', 'Walang produktong konti na lang')))),
                    ..._products.where((p) => (p['stock'] as int) <= (p['reorder_level'] as int)).take(10).map((p) {
                      final stock = p['stock'] as int;
                      final reorder = p['reorder_level'] as int;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: const Icon(Icons.warning, color: Colors.orange),
                          title: Text(p['name']),
                          subtitle: Text('${_getText('Stock', 'Stock')}: $stock | ${_getText('Reorder at', 'Order sa')}: $reorder'),
                          trailing: Text(formatPeso(p['selling_price'])),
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
      ),
    );
  }

  Widget _buildPeriodChip(String period, String label) {
    final isSelected = _selectedPeriod == period;
    return Expanded(
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _selectedPeriod = period),
        backgroundColor: Colors.grey[200],
        selectedColor: Colors.green,
        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600]), textAlign: TextAlign.center),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Colors.grey[600])),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}