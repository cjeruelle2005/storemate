import 'package:flutter/material.dart';
import '../models/database.dart';
import '../utils/helpers.dart';
import 'restock_history_screen.dart';

class ProductsScreen extends StatefulWidget {
  final String language;
  const ProductsScreen({super.key, required this.language});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<String> _categories = ['All'];

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await _db.getAllProducts();
      Set<String> cats = {'All'};
      for (var p in products) {
        if (p['category'] != null && p['category'].toString().isNotEmpty) {
          cats.add(p['category'].toString());
        }
      }
      setState(() {
        _products = products;
        _categories = cats.toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading products', 'Error sa pag-load ng produkto'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  void _showMessage(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  List<Map<String, dynamic>> get _filteredProducts {
    var filtered = _products;
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((p) => p['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase())).toList();
    }
    if (_selectedCategory != 'All') {
      filtered = filtered.where((p) => p['category'] == _selectedCategory).toList();
    }
    return filtered;
  }

  void _showAddProductDialog() {
    final nameCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Add Product', 'Magdagdag ng Produkto')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: _getText('Product Name', 'Pangalan ng Produkto'))),
              const SizedBox(height: 8),
              TextField(controller: categoryCtrl, decoration: InputDecoration(labelText: _getText('Category', 'Kategorya'))),
              const SizedBox(height: 8),
              TextField(controller: priceCtrl, decoration: InputDecoration(labelText: _getText('Selling Price (₱)', 'Presyo ng Benta (₱)')), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextField(controller: stockCtrl, decoration: InputDecoration(labelText: _getText('Stock', 'Stock')), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter product name', 'Pakilagay ang pangalan ng produkto'));
                return;
              }
              final price = double.tryParse(priceCtrl.text) ?? 0;
              final stock = int.tryParse(stockCtrl.text) ?? 0;
              await _db.addProduct(
                name: name,
                category: categoryCtrl.text.trim().isEmpty ? null : categoryCtrl.text.trim(),
                sellingPrice: price,
                stock: stock,
              );
              Navigator.pop(ctx);
              _showMessage(_getText('Product added successfully!', 'Matagumpay na naidagdag ang produkto!'));
              _loadProducts();
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  void _showEditProductDialog(Map<String, dynamic> product) {
    final nameCtrl = TextEditingController(text: product['name']);
    final categoryCtrl = TextEditingController(text: product['category'] ?? '');
    final priceCtrl = TextEditingController(text: (product['selling_price'] ?? 0).toString());
    final stockCtrl = TextEditingController(text: (product['stock'] ?? 0).toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Edit Product', 'Baguhin ang Produkto')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: _getText('Product Name', 'Pangalan ng Produkto'))),
              const SizedBox(height: 8),
              TextField(controller: categoryCtrl, decoration: InputDecoration(labelText: _getText('Category', 'Kategorya'))),
              const SizedBox(height: 8),
              TextField(controller: priceCtrl, decoration: InputDecoration(labelText: _getText('Selling Price (₱)', 'Presyo ng Benta (₱)')), keyboardType: TextInputType.number),
              const SizedBox(height: 8),
              TextField(controller: stockCtrl, decoration: InputDecoration(labelText: _getText('Stock', 'Stock')), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter product name', 'Pakilagay ang pangalan ng produkto'));
                return;
              }
              final price = double.tryParse(priceCtrl.text) ?? 0;
              final stock = int.tryParse(stockCtrl.text) ?? 0;
              await _db.updateProduct(
                id: product['id'],
                name: name,
                category: categoryCtrl.text.trim().isEmpty ? null : categoryCtrl.text.trim(),
                sellingPrice: price,
                stock: stock,
              );
              Navigator.pop(ctx);
              _showMessage(_getText('Product updated successfully!', 'Matagumpay na na-update ang produkto!'));
              _loadProducts();
            },
            child: Text(_getText('Save', 'I-save')),
          ),
        ],
      ),
    );
  }

  void _showRestockDialog(Map<String, dynamic> product) {
    final qtyCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${_getText('Restock', 'Restock')} - ${product['name']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_getText('Current Stock', 'Kasalukuyang Stock')}: ${product['stock']}'),
            const SizedBox(height: 8),
            TextField(controller: qtyCtrl, decoration: InputDecoration(labelText: _getText('Quantity to add', 'Dami na idadagdag')), keyboardType: TextInputType.number),
            const SizedBox(height: 8),
            TextField(controller: notesCtrl, decoration: InputDecoration(labelText: _getText('Notes (Optional)', 'Paalala (Opsyonal)'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(qtyCtrl.text);
              if (qty == null || qty <= 0) {
                _showMessage(_getText('Enter a valid quantity', 'Maglagay ng tamang dami'));
                return;
              }
              final newStock = (product['stock'] as int) + qty;
              await _db.updateStock(product['id'], newStock);
              await _db.addRestock(product['id'], qty, notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim());
              Navigator.pop(ctx);
              _showMessage(_getText('Restock successful!', 'Matagumpay ang restock!'));
              _loadProducts();
            },
            child: Text(_getText('Restock', 'Restock')),
          ),
        ],
      ),
    );
  }

  void _showRestockHistory(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (_) => RestockHistoryScreen(
        productId: product['id'],
        productName: product['name'],
        language: widget.language,
      ),
    );
  }

  void _confirmDeleteProduct(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Delete Product', 'Burahin ang Produkto')),
        content: Text(_getText('Are you sure you want to delete this product?', 'Sigurado ka bang gusto mong burahin ang produktong ito?')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              await _db.deleteProduct(product['id']);
              Navigator.pop(ctx);
              _showMessage(_getText('Product deleted successfully!', 'Matagumpay na nabura ang produkto!'));
              _loadProducts();
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredProducts;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Products', 'Tinda')),
        centerTitle: true,
        // No add icon in AppBar – moved to FAB
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: _getText('Search products...', 'Maghanap ng produkto...'),
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              onChanged: (v) => setState(() => _searchQuery = v),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _selectedCategory == cat;
                return FilterChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  backgroundColor: Colors.grey[200],
                  selectedColor: Colors.green,
                  labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? Center(child: Text(_getText('No products found.', 'Walang nakitang produkto.')))
                    : GridView.builder(
                        padding: const EdgeInsets.all(12),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 0.9,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final p = filtered[index];
                          final stock = p['stock'] as int? ?? 0;
                          final price = p['selling_price'] as double? ?? 0;
                          final isLowStock = stock <= 5;
                          return Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(p['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
                                        const SizedBox(height: 4),
                                        Text(formatPeso(price), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                                        const SizedBox(height: 4),
                                        Text('${_getText('Stock', 'Stock')}: $stock', style: TextStyle(fontSize: 12, color: isLowStock ? Colors.red : Colors.grey[600])),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => _showRestockDialog(p),
                                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4)),
                                          child: Text(_getText('Restock', 'Restock'), style: const TextStyle(fontSize: 11)),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () => _showRestockHistory(p),
                                          style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 4)),
                                          child: Text(_getText('View', 'Tingnan'), style: const TextStyle(fontSize: 11)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 18),
                                        onPressed: () => _showEditProductDialog(p),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                                        onPressed: () => _confirmDeleteProduct(p),
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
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
        onPressed: _showAddProductDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }
}