import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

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
    setState(() {
      _isLoading = true;
    });

    try {
      final customers = await _db.getAllCustomers();
      setState(() {
        _customers = customers;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading customers: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading customers', 'Error sa pag-load ng customer'));
    }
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

  List<Map<String, dynamic>> get _filteredCustomers {
    var filtered = _customers;

    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((customer) {
        final name = customer['name'].toString().toLowerCase();
        final phone = customer['phone']?.toString().toLowerCase() ?? '';
        return name.contains(_searchQuery.toLowerCase()) ||
            phone.contains(_searchQuery.toLowerCase());
      }).toList();
    }

    if (_filterType == 'has_balance') {
      filtered = filtered.where((c) => (c['balance'] as double) > 0).toList();
    } else if (_filterType == 'zero_balance') {
      filtered = filtered.where((c) => (c['balance'] as double) == 0).toList();
    }

    filtered.sort((a, b) => (b['balance'] as double).compareTo(a['balance'] as double));

    return filtered;
  }

  double get _totalUtang {
    return _filteredCustomers.fold(0, (sum, c) => sum + (c['balance'] as double));
  }

  int get _customersWithUtang {
    return _filteredCustomers.where((c) => (c['balance'] as double) > 0).length;
  }

  void _showAddCustomerDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final addressController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Add New Customer', 'Magdagdag ng Bagong Customer')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: _getText('Customer Name', 'Pangalan ng Customer'),
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: InputDecoration(
                labelText: _getText('Phone Number (Optional)', 'Numero ng Telepono (Opsyonal)'),
                border: const OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addressController,
              decoration: InputDecoration(
                labelText: _getText('Address (Optional)', 'Address (Opsyonal)'),
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameController.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter customer name', 'Pakilagay ang pangalan ng customer'));
                return;
              }

              try {
                await _db.addCustomer(
                  name,
                  phoneController.text.trim().isEmpty ? null : phoneController.text.trim(),
                  address: addressController.text.trim().isEmpty ? null : addressController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Customer added successfully!', 'Matagumpay na naidagdag ang customer!'));
                _loadCustomers();
              } catch (e) {
                _showMessage(_getText('Error adding customer', 'Error sa pagdagdag ng customer'));
              }
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  void _showAddUtangDialog(Map<String, dynamic> customer) {
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_getText('Add Utang', 'Magdagdag ng Utang')} - ${customer['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${_getText('Current Balance', 'Kasalukuyang Utang')}: ${_formatPeso(customer['balance'])}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: _getText('Amount (₱)', 'Halaga (₱)'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }

              try {
                await _db.addUtang(customer['id'], amount);
                Navigator.pop(context);
                _showMessage(_getText('Utang added successfully!', 'Matagumpay na naidagdag ang utang!'));
                _loadCustomers();
              } catch (e) {
                _showMessage(_getText('Error adding utang', 'Error sa pagdagdag ng utang'));
              }
            },
            child: Text(_getText('Add Utang', 'Idagdag ang Utang')),
          ),
        ],
      ),
    );
  }

  void _showPaymentDialog(Map<String, dynamic> customer) {
    final amountController = TextEditingController();
    final remainingBalance = customer['balance'] as double;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${_getText('Record Payment', 'Mag-record ng Bayad')} - ${customer['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${_getText('Current Balance', 'Kasalukuyang Utang')}: ${_formatPeso(remainingBalance)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              decoration: InputDecoration(
                labelText: _getText('Payment Amount (₱)', 'Halaga ng Bayad (₱)'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.payment),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildQuickAmountButton(50, amountController),
                _buildQuickAmountButton(100, amountController),
                _buildQuickAmountButton(200, amountController),
                _buildQuickAmountButton(500, amountController),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(amountController.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }

              if (amount > remainingBalance) {
                _showMessage(_getText(
                  'Payment amount cannot exceed balance',
                  'Ang halaga ng bayad ay hindi dapat lumampas sa utang',
                ));
                return;
              }

              try {
                await _db.recordPayment(customer['id'], amount);
                Navigator.pop(context);
                _showMessage(_getText('Payment recorded successfully!', 'Matagumpay na na-record ang bayad!'));
                _loadCustomers();
              } catch (e) {
                _showMessage(_getText('Error recording payment', 'Error sa pag-record ng bayad'));
              }
            },
            child: Text(_getText('Record Payment', 'I-record ang Bayad')),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAmountButton(double amount, TextEditingController controller) {
    return ElevatedButton(
      onPressed: () {
        controller.text = amount.toString();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[200],
        foregroundColor: Colors.green,
        minimumSize: const Size(50, 40),
      ),
      child: Text('₱${amount.toStringAsFixed(0)}'),
    );
  }

  void _confirmDeleteCustomer(Map<String, dynamic> customer) {
    final hasBalance = (customer['balance'] as double) > 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Delete Customer', 'Burahin ang Customer')),
        content: Text(
          hasBalance
              ? _getText(
                  'Customer "${customer['name']}" still has a balance of ${_formatPeso(customer['balance'])}. Delete anyway?',
                  'Ang customer na "${customer['name']}" ay may utang na ${_formatPeso(customer['balance'])}. Burahin pa rin?',
                )
              : _getText(
                  'Are you sure you want to delete "${customer['name']}"?',
                  'Sigurado ka bang gusto mong burahin si "${customer['name']}"?',
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await _db.deleteCustomer(customer['id']);
                Navigator.pop(context);
                _showMessage(_getText('Customer deleted successfully!', 'Matagumpay na nabura ang customer!'));
                _loadCustomers();
              } catch (e) {
                _showMessage(_getText('Error deleting customer', 'Error sa pagbura ng customer'));
              }
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredCustomers = _filteredCustomers;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Customers', 'Customer')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showAddCustomerDialog,
                tooltip: _getText('Add Customer', 'Magdagdag ng Customer'),
              ),
            ],
          ),

          // Summary Card
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        label: _getText('Total Utang', 'Kabuuang Utang'),
                        value: _formatPeso(_totalUtang),
                        color: Colors.red,
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey[300],
                      ),
                      _buildSummaryItem(
                        label: _getText('With Utang', 'May Utang'),
                        value: '$_customersWithUtang/${filteredCustomers.length}',
                        color: Colors.orange,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Search and Filter
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: _getText('Search customers...', 'Maghanap ng customer...'),
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey[50],
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildFilterChip(
                        label: _getText('All', 'Lahat'),
                        value: 'all',
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: _getText('With Utang', 'May Utang'),
                        value: 'has_balance',
                      ),
                      const SizedBox(width: 8),
                      _buildFilterChip(
                        label: _getText('No Utang', 'Walang Utang'),
                        value: 'zero_balance',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Customer List
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredCustomers.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.people_outline, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _getText('No customers found.', 'Walang nakitang customer.'),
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
                    final customer = filteredCustomers[index];
                    final balance = customer['balance'] as double;
                    final hasBalance = balance > 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    customer['name'],
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                if (hasBalance)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red[100],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _getText('HAS UTANG', 'MAY UTANG'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.red[800],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${_getText('Balance', 'Utang')}: ${_formatPeso(balance)}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: hasBalance ? Colors.red : Colors.green,
                              ),
                            ),
                            if (customer['phone'] != null && customer['phone'].toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  '📞 ${customer['phone']}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                              ),
                            if (customer['address'] != null && customer['address'].toString().isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  '📍 ${customer['address']}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                              ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _showAddUtangDialog(customer),
                                  icon: const Icon(Icons.add, size: 18),
                                  label: Text(_getText('Add Utang', 'Magdagdag ng Utang')),
                                ),
                                const SizedBox(width: 8),
                                if (hasBalance)
                                  ElevatedButton.icon(
                                    onPressed: () => _showPaymentDialog(customer),
                                    icon: const Icon(Icons.payment, size: 18),
                                    label: Text(_getText('Pay', 'Magbayad')),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                IconButton(
                                  onPressed: () => _confirmDeleteCustomer(customer),
                                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: filteredCustomers.length,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddCustomerDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required String value,
  }) {
    final isSelected = _filterType == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterType = value;
        });
      },
      backgroundColor: Colors.grey[100],
      selectedColor: Colors.green[100],
      checkmarkColor: Colors.green,
    );
  }
}