import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class TransactionScreen extends StatefulWidget {
  final String language;
  const TransactionScreen({super.key, required this.language});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Map<String, dynamic>> _sales = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedPeriod = 'all'; // all, week, month

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() => _isLoading = true);
    try {
      final sales = await _db.getAllSales();
      setState(() {
        _sales = sales;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading transactions', 'Error sa pag-load ng transaksyon'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  void _showMessage(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  List<Map<String, dynamic>> get _filteredSales {
    var filtered = _sales;
    // Period filter
    final now = DateTime.now();
    if (_selectedPeriod == 'week') {
      final weekAgo = now.subtract(const Duration(days: 7));
      filtered = filtered.where((s) => DateTime.parse(s['created_at']).isAfter(weekAgo)).toList();
    } else if (_selectedPeriod == 'month') {
      final monthAgo = now.subtract(const Duration(days: 30));
      filtered = filtered.where((s) => DateTime.parse(s['created_at']).isAfter(monthAgo)).toList();
    }
    // Search filter (invoice number or customer name)
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((s) =>
          s['invoice_number'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (s['customer_name']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)).toList();
    }
    // Sort by date descending
    filtered.sort((a, b) => b['created_at'].compareTo(a['created_at']));
    return filtered;
  }

  double get _totalSales => _filteredSales.fold(0, (sum, s) => sum + (s['final_amount'] as double? ?? 0));
  double get _totalProfit => _filteredSales.fold(0, (sum, s) => sum + (s['profit'] as double? ?? 0));

  void _showSaleDetails(Map<String, dynamic> sale) async {
    final items = await _db.getSaleItems(sale['id']);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_getText('Sale Details', 'Detalye ng Benta')} #${sale['invoice_number']}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_getText('Date', 'Petsa'), style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(DateFormat('MMM dd, yyyy hh:mm a').format(DateTime.parse(sale['created_at']))),
                const SizedBox(height: 8),
                if (sale['customer_name'] != null && sale['customer_name'].toString().isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_getText('Customer', 'Customer'), style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(sale['customer_name']),
                      const SizedBox(height: 8),
                    ],
                  ),
                Text(_getText('Items', 'Mga Produkto'), style: const TextStyle(fontWeight: FontWeight.bold)),
                const Divider(),
                ...items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${item['quantity']}x ${item['product_id']}'), // You can join with product name if needed
                      Text(formatPeso(item['total_price'])),
                    ],
                  ),
                )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_getText('Total', 'Kabuuan'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(formatPeso(sale['final_amount']), style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_getText('Profit', 'Kita'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(formatPeso(sale['profit']), style: const TextStyle(color: Colors.green)),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Close', 'Isara'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredSales;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Transaction', 'Transaksyon')),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadSales,
            tooltip: _getText('Refresh', 'I-refresh'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and filter bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: _getText('Search by invoice or customer...', 'Maghanap sa invoice o customer...'),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildPeriodChip('all', _getText('All Time', 'Lahat')),
                    const SizedBox(width: 8),
                    _buildPeriodChip('week', _getText('This Week', 'Ngayong Linggo')),
                    const SizedBox(width: 8),
                    _buildPeriodChip('month', _getText('This Month', 'Ngayong Buwan')),
                  ],
                ),
              ],
            ),
          ),
          // Summary cards
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildSummaryItem(_getText('Total Sales', 'Kabuuang Benta'), formatPeso(_totalSales), Colors.blue),
                    Container(width: 1, height: 40, color: Colors.grey[300]),
                    _buildSummaryItem(_getText('Total Profit', 'Kabuuang Kita'), formatPeso(_totalProfit), Colors.green),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          // Transaction list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.receipt_long, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(_getText('No transactions found.', 'Walang nakitang transaksyon.')),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final sale = filtered[index];
                          final date = DateTime.parse(sale['created_at']);
                          final isToday = DateFormat('yyyy-MM-dd').format(date) == DateFormat('yyyy-MM-dd').format(DateTime.now());
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: InkWell(
                              onTap: () => _showSaleDetails(sale),
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            sale['invoice_number'],
                                            style: const TextStyle(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        if (isToday)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: Colors.green[100],
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              _getText('TODAY', 'NGAYON'),
                                              style: TextStyle(fontSize: 10, color: Colors.green[800]),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(DateFormat('MMM dd, yyyy hh:mm a').format(date)),
                                    if (sale['customer_name'] != null && sale['customer_name'].toString().isNotEmpty)
                                      Text('${_getText('Customer', 'Customer')}: ${sale['customer_name']}'),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          formatPeso(sale['final_amount']),
                                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          '${_getText('Profit', 'Kita')}: ${formatPeso(sale['profit'])}',
                                          style: const TextStyle(color: Colors.green),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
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
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}