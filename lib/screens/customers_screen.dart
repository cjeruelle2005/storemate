import 'package:flutter/material.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class CustomersScreen extends StatefulWidget {
  final String language;
  const CustomersScreen({super.key, required this.language});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Map<String, dynamic>> _customers = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _filterType = 'all'; // all, has_balance, zero_balance

  @override
  void initState() {
    super.initState();
    _loadCustomers();
  }

  Future<void> _loadCustomers() async {
    setState(() => _isLoading = true);
    try {
      final customers = await _db.getAllCustomers();
      setState(() {
        _customers = customers;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading customers', 'Error sa pag-load ng customer'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  void _showMessage(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  List<Map<String, dynamic>> get _filteredCustomers {
    var filtered = _customers;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((c) =>
          c['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (c['phone']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)).toList();
    }
    if (_filterType == 'has_balance') {
      filtered = filtered.where((c) => (c['balance'] as double) > 0).toList();
    } else if (_filterType == 'zero_balance') {
      filtered = filtered.where((c) => (c['balance'] as double) == 0).toList();
    }
    filtered.sort((a, b) => (b['balance'] as double).compareTo(a['balance'] as double));
    return filtered;
  }

  double get _totalUtang => _filteredCustomers.fold(0, (sum, c) => sum + (c['balance'] as double));
  int get _customersWithUtang => _filteredCustomers.where((c) => (c['balance'] as double) > 0).length;

  void _showAddCustomerDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Add New Customer', 'Magdagdag ng Bagong Customer')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: _getText('Customer Name', 'Pangalan ng Customer'))),
            const SizedBox(height: 8),
            TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: _getText('Phone Number (Optional)', 'Numero ng Telepono (Opsyonal)')), keyboardType: TextInputType.phone),
            const SizedBox(height: 8),
            TextField(controller: addressCtrl, decoration: InputDecoration(labelText: _getText('Address (Optional)', 'Address (Opsyonal)'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter customer name', 'Pakilagay ang pangalan ng customer'));
                return;
              }
              await _db.addCustomer(
                name,
                phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
              );
              Navigator.pop(ctx);
              _showMessage(_getText('Customer added successfully!', 'Matagumpay na naidagdag ang customer!'));
              _loadCustomers();
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  void _showAddUtangDialog(Map<String, dynamic> customer) {
    final amountCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_getText('Add Utang', 'Magdagdag ng Utang')} - ${customer['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_getText('Current Balance', 'Kasalukuyang Utang')}: ${formatPeso(customer['balance'])}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: amountCtrl, decoration: InputDecoration(labelText: _getText('Amount (₱)', 'Halaga (₱)')), keyboardType: TextInputType.number, autofocus: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }
              await _db.addUtang(customer['id'], amount);
              Navigator.pop(ctx);
              _showMessage(_getText('Utang added successfully!', 'Matagumpay na naidagdag ang utang!'));
              _loadCustomers();
            },
            child: Text(_getText('Add Utang', 'Idagdag ang Utang')),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(Map<String, dynamic> customer) {
    final amountCtrl = TextEditingController();
    final remainingBalance = customer['balance'] as double;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_getText('Record Payment', 'Mag-record ng Bayad')} - ${customer['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_getText('Current Balance', 'Kasalukuyang Utang')}: ${formatPeso(remainingBalance)}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: amountCtrl, decoration: InputDecoration(labelText: _getText('Payment Amount (₱)', 'Halaga ng Bayad (₱)')), keyboardType: TextInputType.number, autofocus: true),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [50, 100, 200, 500].map((amt) => ElevatedButton(
                onPressed: () => amountCtrl.text = amt.toString(),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[200]),
                child: Text('₱$amt'),
              )).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountCtrl.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }
              if (amount > remainingBalance) {
                _showMessage(_getText('Payment amount cannot exceed balance', 'Ang halaga ng bayad ay hindi dapat lumampas sa utang'));
                return;
              }
              await _db.recordPayment(customer['id'], amount);
              Navigator.pop(ctx);
              _showMessage(_getText('Payment recorded successfully!', 'Matagumpay na na-record ang bayad!'));
              _loadCustomers();
            },
            child: Text(_getText('Record Payment', 'I-record ang Bayad')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCustomer(Map<String, dynamic> customer) {
    final hasBalance = (customer['balance'] as double) > 0;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Delete Customer', 'Burahin ang Customer')),
        content: Text(hasBalance
            ? _getText('Customer "${customer['name']}" still has a balance of ${formatPeso(customer['balance'])}. Delete anyway?', 'Ang customer na "${customer['name']}" ay may utang na ${formatPeso(customer['balance'])}. Burahin pa rin?')
            : _getText('Are you sure you want to delete "${customer['name']}"?', 'Sigurado ka bang gusto mong burahin si "${customer['name']}"?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _db.deleteCustomer(customer['id']);
              Navigator.pop(ctx);
              _showMessage(_getText('Customer deleted successfully!', 'Matagumpay na nabura ang customer!'));
              _loadCustomers();
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredCustomers;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Customers', 'Customer')),
        centerTitle: true,
        // No add icon in AppBar – moved to FAB
      ),
      body: RefreshIndicator(
        onRefresh: _loadCustomers,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSummaryItem(_getText('Total Utang', 'Kabuuang Utang'), formatPeso(_totalUtang), Colors.red),
                        Container(width: 1, height: 40, color: Colors.grey[300]),
                        _buildSummaryItem(_getText('With Utang', 'May Utang'), '$_customersWithUtang/${filtered.length}', Colors.orange),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    TextField(
                      decoration: InputDecoration(
                        hintText: _getText('Search customers...', 'Maghanap ng customer...'),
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
                        _buildFilterChip(_getText('All', 'Lahat'), 'all'),
                        const SizedBox(width: 8),
                        _buildFilterChip(_getText('With Utang', 'May Utang'), 'has_balance'),
                        const SizedBox(width: 8),
                        _buildFilterChip(_getText('No Utang', 'Walang Utang'), 'zero_balance'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (_isLoading)
              const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            else if (filtered.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(_getText('No customers found.', 'Walang nakitang customer.')),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final c = filtered[index];
                    final hasBalance = (c['balance'] as double) > 0;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(c['name'], style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
                                if (hasBalance)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.red[100], borderRadius: BorderRadius.circular(8)),
                                    child: Text(_getText('HAS UTANG', 'MAY UTANG'), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.red[800])),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text('${_getText('Balance', 'Utang')}: ${formatPeso(c['balance'])}', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: hasBalance ? Colors.red : Colors.green)),
                            if (c['phone'] != null && c['phone'].toString().isNotEmpty)
                              Padding(padding: const EdgeInsets.only(top: 4), child: Text('📞 ${c['phone']}', style: TextStyle(fontSize: 12, color: Colors.grey[600]))),
                            if (c['address'] != null && c['address'].toString().isNotEmpty)
                              Padding(padding: const EdgeInsets.only(top: 2), child: Text('📍 ${c['address']}', style: TextStyle(fontSize: 12, color: Colors.grey[600]))),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _showAddUtangDialog(c),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(_getText('Add Utang', 'Magdagdag ng Utang')),
                                ),
                                const SizedBox(width: 8),
                                if (hasBalance)
                                  ElevatedButton.icon(
                                    onPressed: () => _showPaymentDialog(c),
                                    icon: const Icon(Icons.payment, size: 18),
                                    label: Text(_getText('Pay', 'Magbayad')),
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                  ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _confirmDeleteCustomer(c),
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }, childCount: filtered.length),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCustomerDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final selected = _filterType == value;
    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => _filterType = value),
      backgroundColor: Colors.grey[100],
      selectedColor: Colors.green[100],
      checkmarkColor: Colors.green,
    );
  }
}