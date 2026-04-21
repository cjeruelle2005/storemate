import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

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

  final List<String> _categories = [
    'All', 'Rent', 'Electricity', 'Water', 'Salary', 'Supplies', 'Repairs', 'Transport', 'Taxes', 'License', 'Other'
  ];

  @override
  void initState() {
    super.initState();
    _loadExpenses();
  }

  Future<void> _loadExpenses() async {
    setState(() => _isLoading = true);
    try {
      final expenses = await _db.getAllExpenses();
      setState(() {
        _expenses = expenses;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading expenses', 'Error sa pag-load ng gastos'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  void _showMessage(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  List<Map<String, dynamic>> get _filteredExpenses {
    var filtered = _expenses;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((e) =>
          e['category'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (e['notes']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false)).toList();
    }
    if (_selectedCategory != 'All') {
      filtered = filtered.where((e) => e['category'] == _selectedCategory).toList();
    }
    filtered = filtered.where((e) {
      final date = DateTime.parse(e['date']);
      return date.month == _selectedDate.month && date.year == _selectedDate.year;
    }).toList();
    filtered.sort((a, b) => b['date'].compareTo(a['date']));
    return filtered;
  }

  double get _totalExpenses => _filteredExpenses.fold(0, (sum, e) => sum + (e['amount'] as double));

  Map<String, double> get _categoryTotals {
    final Map<String, double> totals = {};
    for (var e in _filteredExpenses) {
      totals[e['category']] = (totals[e['category']] ?? 0) + (e['amount'] as double);
    }
    return totals;
  }

  void _showAddExpenseDialog() {
    final amountCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedCat = _categories[1];
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          return AlertDialog(
            title: Text(_getText('Add Expense', 'Magdagdag ng Gastos')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: selectedCat,
                    decoration: InputDecoration(
                      labelText: _getText('Category', 'Kategorya'),
                      border: const OutlineInputBorder(),
                    ),
                    items: _categories.skip(1).map((c) => DropdownMenuItem(
                      value: c,
                      child: Text(_getText(c, _getTagalogCategory(c))),
                    )).toList(),
                    onChanged: (v) => setStateDialog(() => selectedCat = v!),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: amountCtrl,
                    decoration: InputDecoration(
                      labelText: _getText('Amount (₱)', 'Halaga (₱)'),
                      prefixIcon: const Icon(Icons.attach_money),
                      border: const OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    title: Text(_getText('Date', 'Petsa')),
                    subtitle: Text(DateFormat('MMM dd, yyyy').format(selectedDate)),
                    trailing: const Icon(Icons.calendar_today),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: selectedDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setStateDialog(() => selectedDate = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: notesCtrl,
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
                onPressed: () => Navigator.pop(ctx),
                child: Text(_getText('Cancel', 'Kanselahin')),
              ),
              ElevatedButton(
                onPressed: () async {
                  final amount = double.tryParse(amountCtrl.text);
                  if (amount == null || amount <= 0) {
                    _showMessage(_getText('Enter valid amount', 'Maglagay ng tamang halaga'));
                    return;
                  }
                  await _db.addExpense(
                    category: selectedCat,
                    amount: amount,
                    date: selectedDate,
                    notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  );
                  Navigator.pop(ctx);
                  _showMessage(_getText('Expense added', 'Naidagdag ang gastos'));
                  _loadExpenses();
                },
                child: Text(_getText('Add', 'Idagdag')),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteExpense(Map<String, dynamic> expense) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Delete Expense', 'Burahin ang Gastos')),
        content: Text(_getText('Delete this expense?', 'Burahin ang gastos na ito?')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _db.deleteExpense(expense['id']);
              Navigator.pop(ctx);
              _showMessage(_getText('Expense deleted', 'Nabura ang gastos'));
              _loadExpenses();
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  String _getTagalogCategory(String cat) {
    switch (cat) {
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
      default: return cat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredExpenses;
    final catTotals = _categoryTotals;
    final total = _totalExpenses;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Expenses', 'Gastos')),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: _getText('Search expenses...', 'Maghanap ng gastos...'),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((cat) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(cat == 'All' ? _getText('All', 'Lahat') : _getText(cat, _getTagalogCategory(cat))),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() => _selectedCategory = cat),
                        backgroundColor: Colors.grey[200],
                        selectedColor: Colors.green,
                        labelStyle: TextStyle(color: _selectedCategory == cat ? Colors.white : Colors.black),
                      ),
                    )).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_month),
                    const SizedBox(width: 8),
                    Text('${_getText('Month', 'Buwan')}: '),
                    DropdownButton<int>(
                      value: _selectedDate.month,
                      items: List.generate(12, (i) => DropdownMenuItem(value: i+1, child: Text(DateFormat('MMMM').format(DateTime(2000, i+1, 1))))),
                      onChanged: (v) => setState(() => _selectedDate = DateTime(_selectedDate.year, v!, 1)),
                    ),
                    const SizedBox(width: 8),
                    DropdownButton<int>(
                      value: _selectedDate.year,
                      items: List.generate(5, (i) => DropdownMenuItem(value: DateTime.now().year - i, child: Text((DateTime.now().year - i).toString()))),
                      onChanged: (v) => setState(() => _selectedDate = DateTime(v!, _selectedDate.month, 1)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_getText('Total for this month', 'Kabuuan ng buwang ito'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(formatPeso(total), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
                ],
              ),
            ),
          ),
          if (catTotals.isNotEmpty)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_getText('Breakdown by category', 'Paghiwa-hiwalay ayon sa kategorya'), style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    ...catTotals.entries.map((e) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_getText(e.key, _getTagalogCategory(e.key))),
                        Text(formatPeso(e.value)),
                      ],
                    )).toList(),
                  ],
                ),
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.money_off, size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(_getText('No expenses for this month', 'Walang gastos sa buwang ito')),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        itemBuilder: (ctx, index) {
                          final e = filtered[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: Colors.red[100],
                                child: Text('₱', style: TextStyle(color: Colors.red[700])),
                              ),
                              title: Text(_getText(e['category'], _getTagalogCategory(e['category']))),
                              subtitle: Text('${DateFormat('MMM dd, yyyy').format(DateTime.parse(e['date']))}${e['notes'] != null ? ' • ${e['notes']}' : ''}'),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(formatPeso(e['amount']), style: const TextStyle(fontWeight: FontWeight.bold)),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _confirmDeleteExpense(e),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddExpenseDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }
}