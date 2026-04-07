import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class ExpensesScreen extends StatefulWidget {
  final String language;

  const ExpensesScreen({super.key, required this.language});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _expenses = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  DateTime _selectedDate = DateTime.now();
  
  // Dialog controllers
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  String _selectedExpenseCategory = 'Rent';
  DateTime _selectedExpenseDate = DateTime.now();
  
  // Available expense categories
  final List<String> _categories = [
    'Rent',
    'Electricity',
    'Water',
    'Salary',
    'Supplies',
    'Repairs',
    'Transport',
    'Taxes',
    'License',
    'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final expenses = await _db.getAllExpenses();
      setState(() {
        _expenses = expenses;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading expenses: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading expenses', 'Error sa pag-load ng gastos'));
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

  List<Map<String, dynamic>> get _filteredExpenses {
    var filtered = _expenses;
    
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((expense) {
        return expense['category'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
            (expense['notes']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
      }).toList();
    }
    
    // Apply category filter
    if (_selectedCategory != 'All') {
      filtered = filtered.where((expense) {
        return expense['category'] == _selectedCategory;
      }).toList();
    }
    
    return filtered;
  }

  double get _totalExpenses {
    return _filteredExpenses.fold(0, (sum, item) => sum + (item['amount'] as double? ?? 0));
  }

  double get _monthlyTotal {
    final currentMonth = _selectedDate.month;
    final currentYear = _selectedDate.year;
    return _expenses.where((expense) {
      final expenseDate = DateTime.parse(expense['date']);
      return expenseDate.month == currentMonth && expenseDate.year == currentYear;
    }).fold(0, (sum, item) => sum + (item['amount'] as double? ?? 0));
  }

  Map<String, double> get _categoryTotals {
    final Map<String, double> totals = {};
    for (var expense in _filteredExpenses) {
      final category = expense['category'];
      final amount = expense['amount'] as double? ?? 0;
      totals[category] = (totals[category] ?? 0) + amount;
    }
    return totals;
  }

  void _clearForm() {
    _amountController.clear();
    _notesController.clear();
    _selectedExpenseCategory = 'Rent';
    _selectedExpenseDate = DateTime.now();
  }

  void _showAddExpenseDialog() {
    _clearForm();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Add Expense', 'Magdagdag ng Gastos')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Category Dropdown
              DropdownButtonFormField<String>(
                value: _selectedExpenseCategory,
                decoration: InputDecoration(
                  labelText: _getText('Category', 'Kategorya'),
                  border: const OutlineInputBorder(),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(_getText(category, _getTagalogCategory(category))),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedExpenseCategory = value!;
                  });
                },
              ),
              const SizedBox(height: 12),
              
              // Amount
              TextField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: _getText('Amount (₱)', 'Halaga (₱)'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.attach_money),
                ),
                keyboardType: TextInputType.number,
                autofocus: true,
              ),
              const SizedBox(height: 12),
              
              // Date Picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedExpenseDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedExpenseDate = picked;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: _getText('Date', 'Petsa'),
                    border: const OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('MMM dd, yyyy').format(_selectedExpenseDate)),
                      const Icon(Icons.calendar_today, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Notes
              TextField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: _getText('Notes (Optional)', 'Paalala (Opsyonal)'),
                  border: const OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(_amountController.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }
              
              try {
                await _db.addExpense(
                  category: _selectedExpenseCategory,
                  amount: amount,
                  date: _selectedExpenseDate,
                  notes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Expense added successfully!', 'Matagumpay na naidagdag ang gastos!'));
                _loadExpenses();
              } catch (e) {
                _showMessage(_getText('Error adding expense', 'Error sa pagdagdag ng gastos'));
              }
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  String _getTagalogCategory(String category) {
    switch (category) {
      case 'Rent': return 'Upa';
      case 'Electricity': return 'Kuryente';
      case 'Water': return 'Tubig';
      case 'Salary': return 'Sweldo';
      case 'Supplies': return 'Supplies';
      case 'Repairs': return 'Ayos';
      case 'Transport': return 'Transportasyon';
      case 'Taxes': return 'Buwis';
      case 'License': return 'Lisensya';
      case 'Other': return 'Iba pa';
      default: return category;
    }
  }

  void _showEditExpenseDialog(Map<String, dynamic> expense) {
    _amountController.text = expense['amount'].toString();
    _notesController.text = expense['notes'] ?? '';
    _selectedExpenseCategory = expense['category'];
    _selectedExpenseDate = DateTime.parse(expense['date']);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Edit Expense', 'Baguhin ang Gastos')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Category Dropdown
              DropdownButtonFormField<String>(
                value: _selectedExpenseCategory,
                decoration: InputDecoration(
                  labelText: _getText('Category', 'Kategorya'),
                  border: const OutlineInputBorder(),
                ),
                items: _categories.map((category) {
                  return DropdownMenuItem(
                    value: category,
                    child: Text(_getText(category, _getTagalogCategory(category))),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedExpenseCategory = value!;
                  });
                },
              ),
              const SizedBox(height: 12),
              
              // Amount
              TextField(
                controller: _amountController,
                decoration: InputDecoration(
                  labelText: _getText('Amount (₱)', 'Halaga (₱)'),
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.attach_money),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              
              // Date Picker
              InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _selectedExpenseDate,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) {
                    setState(() {
                      _selectedExpenseDate = picked;
                    });
                  }
                },
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: _getText('Date', 'Petsa'),
                    border: const OutlineInputBorder(),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormat('MMM dd, yyyy').format(_selectedExpenseDate)),
                      const Icon(Icons.calendar_today, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Notes
              TextField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: _getText('Notes (Optional)', 'Paalala (Opsyonal)'),
                  border: const OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(_amountController.text);
              if (amount == null || amount <= 0) {
                _showMessage(_getText('Please enter a valid amount', 'Pakilagay ang tamang halaga'));
                return;
              }
              
              try {
                final db = await _db.database;
                await db.update(
                  'expenses',
                  {
                    'category': _selectedExpenseCategory,
                    'amount': amount,
                    'date': _selectedExpenseDate.toIso8601String().substring(0, 10),
                    'notes': _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
                  },
                  where: 'id = ?',
                  whereArgs: [expense['id']],
                );
                Navigator.pop(context);
                _showMessage(_getText('Expense updated successfully!', 'Matagumpay na na-update ang gastos!'));
                _loadExpenses();
              } catch (e) {
                _showMessage(_getText('Error updating expense', 'Error sa pag-update ng gastos'));
              }
            },
            child: Text(_getText('Save', 'I-save')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteExpense(Map<String, dynamic> expense) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Delete Expense', 'Burahin ang Gastos')),
        content: Text(
          _getText(
            'Are you sure you want to delete this ${expense['category']} expense of ${_formatPeso(expense['amount'])}?',
            'Sigurado ka bang gusto mong burahin ang ${_getTagalogCategory(expense['category'])} na gastos na ${_formatPeso(expense['amount'])}?',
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
                await _db.deleteExpense(expense['id']);
                Navigator.pop(context);
                _showMessage(_getText('Expense deleted successfully!', 'Matagumpay na nabura ang gastos!'));
                _loadExpenses();
              } catch (e) {
                _showMessage(_getText('Error deleting expense', 'Error sa pagbura ng gastos'));
              }
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  void _showExpenseDetails(Map<String, dynamic> expense) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[100],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.receipt, color: Colors.red[700], size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getText(expense['category'], _getTagalogCategory(expense['category'])),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        DateFormat('MMM dd, yyyy').format(DateTime.parse(expense['date'])),
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),
            _buildDetailRow(
              Icons.attach_money,
              _getText('Amount', 'Halaga'),
              _formatPeso(expense['amount']),
            ),
            if (expense['notes'] != null && expense['notes'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              _buildDetailRow(
                Icons.note,
                _getText('Notes', 'Paalala'),
                expense['notes'],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showEditExpenseDialog(expense);
                  },
                  icon: const Icon(Icons.edit),
                  label: Text(_getText('Edit', 'Baguhin')),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _confirmDeleteExpense(expense);
                  },
                  icon: const Icon(Icons.delete, color: Colors.red),
                  label: Text(_getText('Delete', 'Burahin')),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[600]),
        const SizedBox(width: 12),
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredExpenses = _filteredExpenses;
    final categoryTotals = _categoryTotals;
    final categoriesList = categoryTotals.keys.toList()..sort();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Expenses', 'Gastos')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showAddExpenseDialog,
                tooltip: _getText('Add Expense', 'Magdagdag ng Gastos'),
              ),
            ],
          ),

          // Search and Filter
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: _getText('Search expenses...', 'Maghanap ng gastos...'),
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
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _categories.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final category = index == 0 ? 'All' : _categories[index - 1];
                        final isSelected = _selectedCategory == category;
                        return FilterChip(
                          label: Text(category == 'All' ? _getText('All', 'Lahat') : _getText(category, _getTagalogCategory(category))),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = category;
                            });
                          },
                          backgroundColor: Colors.grey[200],
                          selectedColor: Colors.green,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Summary Cards
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      title: _getText('Total Expenses', 'Kabuuang Gastos'),
                      value: _formatPeso(_totalExpenses),
                      icon: Icons.money_off,
                      color: Colors.red,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildSummaryCard(
                      title: _getText('This Month', 'Ngayong Buwan'),
                      value: _formatPeso(_monthlyTotal),
                      icon: Icons.calendar_month,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Category Breakdown
          if (categoriesList.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _getText('Breakdown by Category', 'Paghiwa-hiwalay ayon sa Kategorya'),
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        ...categoriesList.map((category) {
                          final amount = categoryTotals[category] ?? 0;
                          final percentage = _totalExpenses > 0 ? (amount / _totalExpenses) * 100 : 0;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(_getText(category, _getTagalogCategory(category))),
                                    Text(_formatPeso(amount)),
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
                                Text(
                                  '${percentage.toStringAsFixed(1)}%',
                                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ],
                    ),
                  ),
                ),
              ),
            ),

          // Expenses List
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredExpenses.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.money_off, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _getText('No expenses found.', 'Walang nakitang gastos.'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getText('Tap the + button to add your first expense.', 'Pindutin ang + button para magdagdag ng gastos.'),
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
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
                    final expense = filteredExpenses[index];
                    final expenseDate = DateTime.parse(expense['date']);
                    final isCurrentMonth = expenseDate.month == DateTime.now().month && 
                                           expenseDate.year == DateTime.now().year;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        onTap: () => _showExpenseDetails(expense),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // Category Icon
                              Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: isCurrentMonth ? Colors.red[100] : Colors.grey[100],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _getCategoryIcon(expense['category']),
                                  color: isCurrentMonth ? Colors.red[700] : Colors.grey[600],
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Expense Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (isCurrentMonth)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: Colors.red[100],
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          _getText('THIS MONTH', 'NGAYONG BUWAN'),
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.red[800],
                                          ),
                                        ),
                                      ),
                                    Text(
                                      _getText(expense['category'], _getTagalogCategory(expense['category'])),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM dd, yyyy').format(expenseDate),
                                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                    ),
                                    if (expense['notes'] != null && expense['notes'].toString().isNotEmpty)
                                      Text(
                                        expense['notes'],
                                        style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                  ],
                                ),
                              ),
                              // Amount
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _formatPeso(expense['amount']),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red,
                                    ),
                                  ),
                                  Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: filteredExpenses.length,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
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

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Rent': return Icons.home;
      case 'Electricity': return Icons.bolt;
      case 'Water': return Icons.water_drop;
      case 'Salary': return Icons.people;
      case 'Supplies': return Icons.inventory;
      case 'Repairs': return Icons.build;
      case 'Transport': return Icons.directions_car;
      case 'Taxes': return Icons.receipt;
      case 'License': return Icons.assignment;
      default: return Icons.money_off;
    }
  }
}