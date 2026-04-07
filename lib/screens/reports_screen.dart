import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/database.dart';

class ReportsScreen extends StatefulWidget {
  final String language;

  const ReportsScreen({super.key, required this.language});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  // Report data
  List<Map<String, dynamic>> _dailySales = [];
  List<Map<String, dynamic>> _bestSellers = [];
  List<Map<String, dynamic>> _expenses = [];
  
  bool _isLoading = true;
  String _selectedPeriod = 'week'; // week, month, year
  String _selectedReportType = 'sales'; // sales, profit, products, expenses
  
  // Date range for custom reports
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _loadReportData();
  }

  Future<void> _loadReportData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load data based on period
      final sales = await _getSalesData();
      final bestSellers = await _db.getBestSellers(limit: 10);
      final expenses = await _getExpensesData();
      
      setState(() {
        _dailySales = sales;
        _bestSellers = bestSellers;
        _expenses = expenses;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading reports: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading reports', 'Error sa pag-load ng ulat'));
    }
  }

  Future<List<Map<String, dynamic>>> _getSalesData() async {
    final db = await _db.database;
    
    String dateFilter = '';
    final now = DateTime.now();
    
    switch (_selectedPeriod) {
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        dateFilter = "date(created_at) >= date('${weekAgo.toIso8601String().substring(0, 10)}')";
        break;
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        dateFilter = "date(created_at) >= date('${monthAgo.toIso8601String().substring(0, 10)}')";
        break;
      case 'year':
        final yearAgo = now.subtract(const Duration(days: 365));
        dateFilter = "date(created_at) >= date('${yearAgo.toIso8601String().substring(0, 10)}')";
        break;
      default:
        dateFilter = "1=1";
    }
    
    final result = await db.rawQuery('''
      SELECT 
        date(created_at) as sale_date,
        COUNT(*) as transaction_count,
        SUM(final_amount) as total_sales,
        SUM(profit) as total_profit
      FROM sales
      WHERE $dateFilter
      GROUP BY date(created_at)
      ORDER BY sale_date DESC
    ''');
    
    return result;
  }

  Future<List<Map<String, dynamic>>> _getExpensesData() async {
    final db = await _db.database;
    
    String dateFilter = '';
    final now = DateTime.now();
    
    switch (_selectedPeriod) {
      case 'week':
        final weekAgo = now.subtract(const Duration(days: 7));
        dateFilter = "date >= '${weekAgo.toIso8601String().substring(0, 10)}'";
        break;
      case 'month':
        final monthAgo = now.subtract(const Duration(days: 30));
        dateFilter = "date >= '${monthAgo.toIso8601String().substring(0, 10)}'";
        break;
      case 'year':
        final yearAgo = now.subtract(const Duration(days: 365));
        dateFilter = "date >= '${yearAgo.toIso8601String().substring(0, 10)}'";
        break;
      default:
        dateFilter = "1=1";
    }
    
    final result = await db.rawQuery('''
      SELECT 
        category,
        SUM(amount) as total_amount,
        COUNT(*) as count
      FROM expenses
      WHERE $dateFilter
      GROUP BY category
      ORDER BY total_amount DESC
    ''');
    
    return result;
  }

  String _getText(String en, String tl) {
    return widget.language == 'en' ? en : tl;
  }

  String _formatPeso(double amount) {
    return NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  double get _totalSales {
    return _dailySales.fold(0, (sum, item) => sum + (item['total_sales'] as double? ?? 0));
  }

  double get _totalProfit {
    return _dailySales.fold(0, (sum, item) => sum + (item['total_profit'] as double? ?? 0));
  }

  int get _totalTransactions {
    return _dailySales.fold(0, (sum, item) => sum + (item['transaction_count'] as int? ?? 0));
  }

  double get _totalExpenses {
    return _expenses.fold(0, (sum, item) => sum + (item['total_amount'] as double? ?? 0));
  }

  double get _netProfit {
    return _totalProfit - _totalExpenses;
  }

  List<FlSpot> get _salesChartSpots {
    final List<Map<String, dynamic>> sortedSales = List.from(_dailySales);
    sortedSales.sort((a, b) => a['sale_date'].compareTo(b['sale_date']));
    
    if (sortedSales.isEmpty) return [];
    
    final spots = <FlSpot>[];
    for (int i = 0; i < sortedSales.length; i++) {
      final sale = sortedSales[i];
      spots.add(FlSpot(i.toDouble(), sale['total_sales'] as double? ?? 0));
    }
    return spots;
  }

  List<FlSpot> get _profitChartSpots {
    final List<Map<String, dynamic>> sortedSales = List.from(_dailySales);
    sortedSales.sort((a, b) => a['sale_date'].compareTo(b['sale_date']));
    
    if (sortedSales.isEmpty) return [];
    
    final spots = <FlSpot>[];
    for (int i = 0; i < sortedSales.length; i++) {
      final sale = sortedSales[i];
      spots.add(FlSpot(i.toDouble(), sale['total_profit'] as double? ?? 0));
    }
    return spots;
  }

  void _showDateRangePicker() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(
        start: _startDate ?? DateTime.now().subtract(const Duration(days: 30)),
        end: _endDate ?? DateTime.now(),
      ),
    );
    
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
        _selectedPeriod = 'custom';
      });
      _loadReportData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Reports', 'Ulat')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.calendar_today),
                onPressed: _showDateRangePicker,
                tooltip: _getText('Date Range', 'Petsa'),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadReportData,
                tooltip: _getText('Refresh', 'I-refresh'),
              ),
            ],
          ),

          // Period Filter
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  Row(
                    children: [
                      _buildPeriodButton('week', _getText('This Week', 'Ngayong Linggo')),
                      const SizedBox(width: 8),
                      _buildPeriodButton('month', _getText('This Month', 'Ngayong Buwan')),
                      const SizedBox(width: 8),
                      _buildPeriodButton('year', _getText('This Year', 'Ngayong Taon')),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _showDateRangePicker,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _selectedPeriod == 'custom' ? Colors.green : Colors.grey[200],
                            foregroundColor: _selectedPeriod == 'custom' ? Colors.white : Colors.grey[700],
                          ),
                          child: Text(_getText('Custom', 'Custom')),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Report Type Tabs
                  Row(
                    children: [
                      _buildReportTypeButton('sales', _getText('Sales', 'Benta'), Icons.receipt),
                      const SizedBox(width: 8),
                      _buildReportTypeButton('profit', _getText('Profit', 'Kita'), Icons.trending_up),
                      const SizedBox(width: 8),
                      _buildReportTypeButton('products', _getText('Products', 'Produkto'), Icons.inventory),
                      const SizedBox(width: 8),
                      _buildReportTypeButton('expenses', _getText('Expenses', 'Gastos'), Icons.money_off),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Report Content
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Summary Cards
                  _buildSummarySection(),
                  const SizedBox(height: 24),
                  
                  // Main Report Content
                  if (_selectedReportType == 'sales') _buildSalesReport(),
                  if (_selectedReportType == 'profit') _buildProfitReport(),
                  if (_selectedReportType == 'products') _buildProductsReport(),
                  if (_selectedReportType == 'expenses') _buildExpensesReport(),
                  
                  const SizedBox(height: 80),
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
          });
          _loadReportData();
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

  Widget _buildReportTypeButton(String type, String label, IconData icon) {
    final isSelected = _selectedReportType == type;
    return Expanded(
      child: FilterChip(
        label: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : Colors.grey),
            const SizedBox(width: 4),
            Text(label),
          ],
        ),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedReportType = type;
          });
        },
        backgroundColor: Colors.grey[200],
        selectedColor: Colors.green,
        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
      ),
    );
  }

  Widget _buildSummarySection() {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    label: _getText('Total Sales', 'Kabuuang Benta'),
                    value: _formatPeso(_totalSales),
                    icon: Icons.receipt,
                    color: Colors.blue,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    label: _getText('Total Profit', 'Kabuuang Kita'),
                    value: _formatPeso(_totalProfit),
                    icon: Icons.trending_up,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildSummaryItem(
                    label: _getText('Transactions', 'Transaksyon'),
                    value: _totalTransactions.toString(),
                    icon: Icons.receipt_long,
                    color: Colors.orange,
                  ),
                ),
                Expanded(
                  child: _buildSummaryItem(
                    label: _getText('Expenses', 'Gastos'),
                    value: _formatPeso(_totalExpenses),
                    icon: Icons.money_off,
                    color: Colors.red,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(color: Colors.grey[300]),
            const SizedBox(height: 8),
            _buildSummaryItem(
              label: _getText('Net Profit', 'Netong Kita'),
              value: _formatPeso(_netProfit),
              icon: Icons.account_balance,
              color: _netProfit >= 0 ? Colors.green : Colors.red,
              isLarge: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
    bool isLarge = false,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: isLarge ? 28 : 20),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(fontSize: isLarge ? 12 : 11, color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: isLarge ? 18 : 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildSalesReport() {
    if (_dailySales.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _getText('No sales data for this period', 'Walang benta sa panahong ito'),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getText('Sales Chart', 'Chart ng Benta'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 250,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      return Text(_formatPeso(value).replaceAll('₱', ''), style: const TextStyle(fontSize: 10));
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < _dailySales.length) {
                        return Text(
                          DateFormat('MM/dd').format(DateTime.parse(_dailySales[index]['sale_date'])),
                          style: const TextStyle(fontSize: 10),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: _salesChartSpots,
                  isCurved: true,
                  color: Colors.blue,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.blue.withOpacity(0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _getText('Daily Breakdown', 'Araw-araw na Detalye'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _dailySales.length,
          itemBuilder: (context, index) {
            final sale = _dailySales[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue[100],
                  child: Text(
                    DateFormat('dd').format(DateTime.parse(sale['sale_date'])),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                title: Text(DateFormat('MMM dd, yyyy').format(DateTime.parse(sale['sale_date']))),
                subtitle: Text('${sale['transaction_count']} ${_getText('transactions', 'transaksyon')}'),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatPeso(sale['total_sales']),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _formatPeso(sale['total_profit']),
                      style: TextStyle(fontSize: 11, color: Colors.green),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildProfitReport() {
    if (_dailySales.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _getText('No profit data for this period', 'Walang kita sa panahong ito'),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getText('Profit Chart', 'Chart ng Kita'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 250,
          child: LineChart(
            LineChartData(
              gridData: const FlGridData(show: true),
              titlesData: FlTitlesData(
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      return Text(_formatPeso(value).replaceAll('₱', ''), style: const TextStyle(fontSize: 10));
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < _dailySales.length) {
                        return Text(
                          DateFormat('MM/dd').format(DateTime.parse(_dailySales[index]['sale_date'])),
                          style: const TextStyle(fontSize: 10),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: _profitChartSpots,
                  isCurved: true,
                  color: Colors.green,
                  barWidth: 3,
                  dotData: const FlDotData(show: true),
                  belowBarData: BarAreaData(
                    show: true,
                    color: Colors.green.withOpacity(0.1),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _getText('Profit vs Expenses', 'Kita vs Gastos'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildComparisonBar(
                  _getText('Total Profit', 'Kabuuang Kita'),
                  _totalProfit,
                  Colors.green,
                ),
                const SizedBox(height: 12),
                _buildComparisonBar(
                  _getText('Total Expenses', 'Kabuuang Gastos'),
                  _totalExpenses,
                  Colors.red,
                ),
                const SizedBox(height: 12),
                Divider(),
                const SizedBox(height: 8),
                _buildComparisonBar(
                  _getText('Net Profit', 'Netong Kita'),
                  _netProfit,
                  _netProfit >= 0 ? Colors.green : Colors.red,
                  isBold: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildComparisonBar(String label, double value, Color color, {bool isBold = false}) {
    final maxValue = (_totalProfit + _totalExpenses) > 0 ? (_totalProfit + _totalExpenses) : 1;
    final percentage = (value / maxValue) * 100;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
            Text(
              _formatPeso(value),
              style: TextStyle(
                fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: percentage / 100,
          backgroundColor: Colors.grey[200],
          color: color,
          minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildProductsReport() {
    if (_bestSellers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _getText('No product sales data for this period', 'Walang benta ng produkto sa panahong ito'),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getText('Top Selling Products', 'Pinakamabentang Produkto'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._bestSellers.asMap().entries.map((entry) {
          final index = entry.key;
          final product = entry.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.green[100],
                child: Text(
                  '${index + 1}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green[700]),
                ),
              ),
              title: Text(product['name']),
              subtitle: Text('${product['quantity_sold']} ${_getText('units sold', 'piraso nabenta')}'),
              trailing: Text(
                _formatPeso(product['total_sales']),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildExpensesReport() {
    if (_expenses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            _getText('No expenses for this period', 'Walang gastos sa panahong ito'),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    double totalExpenses = _expenses.fold(0, (sum, item) => sum + (item['total_amount'] as double? ?? 0));
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _getText('Expenses Breakdown', 'Paghiwa-hiwalay ng Gastos'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._expenses.map((expense) {
          final percentage = (expense['total_amount'] / totalExpenses) * 100;
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        expense['category'],
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        _formatPeso(expense['total_amount']),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: percentage / 100,
                    backgroundColor: Colors.grey[200],
                    color: Colors.red,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${percentage.toStringAsFixed(1)}% (${expense['count']} ${_getText('entries', 'entry')})',
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}