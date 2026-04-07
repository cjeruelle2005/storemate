import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class SalesScreen extends StatefulWidget {
  final String language;

  const SalesScreen({super.key, required this.language});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _sales = [];
  bool _isLoading = true;
  String _selectedPeriod = 'week'; // week, month, all

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final sales = await _db.getAllSales();
      setState(() {
        _sales = sales;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading sales: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading sales', 'Error sa pag-load ng benta'));
    }
  }

  String _getText(String en, String tl) {
    return widget.language == 'en' ? en : tl;
  }

  String _formatPeso(double amount) {
    return NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('MMM dd, yyyy hh:mm a').format(date);
    } catch (e) {
      return dateString;
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  List<Map<String, dynamic>> get _filteredSales {
    if (_selectedPeriod == 'all') return _sales;

    final now = DateTime.now();
    return _sales.where((sale) {
      final saleDate = DateTime.parse(sale['created_at']);
      if (_selectedPeriod == 'week') {
        final weekAgo = now.subtract(const Duration(days: 7));
        return saleDate.isAfter(weekAgo);
      } else if (_selectedPeriod == 'month') {
        final monthAgo = now.subtract(const Duration(days: 30));
        return saleDate.isAfter(monthAgo);
      }
      return true;
    }).toList();
  }

  double get _totalSales {
    return _filteredSales.fold(0, (sum, item) => sum + (item['final_amount'] as double? ?? 0));
  }

  double get _totalProfit {
    return _filteredSales.fold(0, (sum, item) => sum + (item['profit'] as double? ?? 0));
  }

  void _showSaleDetails(Map<String, dynamic> sale) async {
    final items = await _db.getSaleItems(sale['id']);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_getText('Sale Details', 'Detalye ng Benta')} #${sale['invoice_number']}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_formatDate(sale['created_at']), style: TextStyle(color: Colors.grey[600])),
                const Divider(),
                ...items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('${item['quantity']}x ${item['product_id']}'),
                      ),
                      Text(_formatPeso(item['total_price'])),
                    ],
                  ),
                )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_getText('Total', 'Kabuuan'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(_formatPeso(sale['final_amount']), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_getText('Profit', 'Kita'), style: TextStyle(color: Colors.green)),
                    Text(_formatPeso(sale['profit']), style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${_getText('Payment', 'Bayad')}: ${sale['payment_method'].toUpperCase()}'),
                if (sale['notes'] != null && sale['notes'].toString().isNotEmpty)
                  Text('${_getText('Notes', 'Paalala')}: ${sale['notes']}'),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Close', 'Isara')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredSales = _filteredSales;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Sales History', 'Kasaysayan ng Benta')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),

          // Summary Cards
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  // Stats Cards
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          title: _getText('Total Sales', 'Kabuuang Benta'),
                          value: _formatPeso(_totalSales),
                          icon: Icons.receipt,
                          color: Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          title: _getText('Total Profit', 'Kabuuang Kita'),
                          value: _formatPeso(_totalProfit),
                          icon: Icons.trending_up,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Period Filter Buttons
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

                  // Records Count
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _getText('Transactions', 'Transaksyon'),
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '${filteredSales.length} ${_getText('records', 'record')}',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Sales List
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredSales.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _getText('No sales records found.', 'Walang nakitang record ng benta.'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final sale = filteredSales[index];
                    final isToday = sale['created_at'].substring(0, 10) == 
                        DateTime.now().toIso8601String().substring(0, 10);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        onTap: () => _showSaleDetails(sale),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // Date icon
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: isToday ? Colors.green[100] : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      DateFormat('dd').format(DateTime.parse(sale['created_at'])),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isToday ? Colors.green : Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM').format(DateTime.parse(sale['created_at'])),
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: isToday ? Colors.green[600] : Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Sales info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (isToday)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.green[100],
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          _getText('TODAY', 'NGAYON'),
                                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green[800]),
                                        ),
                                      ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '#${sale['invoice_number']}',
                                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                    ),
                                    Text(
                                      _formatPeso(sale['final_amount']),
                                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                    ),
                                    Row(
                                      children: [
                                        Icon(Icons.payment, size: 12, color: Colors.grey[500]),
                                        const SizedBox(width: 4),
                                        Text(
                                          sale['payment_method'].toUpperCase(),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                        ),
                                        const SizedBox(width: 8),
                                        Icon(Icons.trending_up, size: 12, color: Colors.green[400]),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatPeso(sale['profit']),
                                          style: TextStyle(fontSize: 11, color: Colors.green[600]),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right, color: Colors.grey[400]),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: filteredSales.length,
                ),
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

  Widget _buildStatCard({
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}