import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';
import 'cart_screen.dart';

class SaleScreen extends StatefulWidget {
  final String language;
  const SaleScreen({super.key, required this.language});

  @override
  State<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends State<SaleScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  Map<int, int> _quantities = {};
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<String> _categories = ['All'];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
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
        _filteredProducts = products;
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

  int get _totalItems => _quantities.values.fold(0, (sum, q) => sum + q);

  void _updateQuantity(int productId, int delta) {
    setState(() {
      int newQty = (_quantities[productId] ?? 0) + delta;
      if (newQty <= 0) {
        _quantities.remove(productId);
      } else {
        final product = _products.firstWhere((p) => p['id'] == productId);
        final stock = product['stock'] as int;
        if (newQty <= stock) {
          _quantities[productId] = newQty;
        } else {
          _showMessage(_getText('Not enough stock', 'Kulang ang stock'));
        }
      }
    });
  }

  void _goToCart() {
    if (_quantities.isEmpty) {
      _showMessage(_getText('Cart is empty', 'Walang laman ang cart'));
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CartScreen(
          language: widget.language,
          quantities: _quantities,
          products: _products,
          onCheckoutComplete: () {
            setState(() => _quantities.clear());
            _loadData();
          },
        ),
      ),
    );
  }

  void _directCheckout() async {
    if (_quantities.isEmpty) {
      _showMessage(_getText('Cart is empty', 'Walang laman ang cart'));
      return;
    }
    double total = 0;
    for (var entry in _quantities.entries) {
      final product = _products.firstWhere((p) => p['id'] == entry.key);
      total += (product['selling_price'] as double) * entry.value;
    }
    _showCheckoutDialog(total);
  }

  void _showCheckoutDialog(double total) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Checkout', 'Magbayad')),
        content: Text('${_getText('Total', 'Kabuuan')}: ${formatPeso(total)}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await _processSale(total);
            },
            child: Text(_getText('Confirm', 'Kumpirma')),
          ),
        ],
      ),
    );
  }

  Future<void> _processSale(double totalAmount) async {
    try {
      String invoice = 'INV-${DateTime.now().millisecondsSinceEpoch}';
      int saleId = await _db.insertSale(
        invoiceNumber: invoice,
        customerId: null,
        totalAmount: totalAmount,
        discount: 0,
        finalAmount: totalAmount,
        paymentMethod: 'cash',
        amountPaid: totalAmount,
        changeAmount: 0,
        profit: 0,
        notes: null,
      );
      double totalProfit = 0;
      for (var entry in _quantities.entries) {
        final product = _products.firstWhere((p) => p['id'] == entry.key);
        int qty = entry.value;
        double price = product['selling_price'] as double;
        double cost = product['cost_price'] as double? ?? 0;
        await _db.insertSaleItem(
          saleId: saleId,
          productId: entry.key,
          quantity: qty,
          unitPrice: price,
          totalPrice: price * qty,
          costPrice: cost,
        );
        totalProfit += (price - cost) * qty;
        int newStock = (product['stock'] as int) - qty;
        await _db.updateStock(entry.key, newStock);
      }
      await _db.updateSaleProfit(saleId, totalProfit);
      setState(() => _quantities.clear());
      _showMessage(_getText('Sale completed!', 'Matagumpay ang benta!'));
      await _loadData();
    } catch (e) {
      _showMessage(_getText('Error processing sale', 'Error sa pagproseso ng benta'));
    }
  }

  void _filterProducts() {
    setState(() {
      _filteredProducts = _products.where((product) {
        final matchesSearch = _searchQuery.isEmpty ||
            product['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
        final matchesCategory = _selectedCategory == 'All' ||
            product['category'] == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Sale', 'Benta')),
        centerTitle: true,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: _goToCart,
                tooltip: _getText('Cart', 'Cart'),
              ),
              if (_totalItems > 0)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text(
                      '$_totalItems',
                      style: const TextStyle(color: Colors.white, fontSize: 10),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search and category filter
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: _getText('Search product...', 'Maghanap ng produkto...'),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                  onChanged: (value) {
                    _searchQuery = value;
                    _filterProducts();
                  },
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      String category = _categories[index];
                      bool isSelected = _selectedCategory == category;
                      return FilterChip(
                        label: Text(category),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _selectedCategory = category;
                            _filterProducts();
                          });
                        },
                        backgroundColor: Colors.grey[200],
                        selectedColor: Colors.green,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Products grid
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                    ? Center(
                        child: Text(
                          _getText('No products found', 'Walang nakitang produkto'),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(8),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.1,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                        itemCount: _filteredProducts.length,
                        itemBuilder: (context, index) {
                          final product = _filteredProducts[index];
                          final int productId = product['id'];
                          final int qty = _quantities[productId] ?? 0;
                          final int stock = product['stock'] as int? ?? 0;
                          final bool isOutOfStock = stock <= 0;
                          final double price = product['selling_price'] as double? ?? 0;
                          return Card(
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: qty > 0
                                  ? BorderSide(color: Colors.green.shade300, width: 1.5)
                                  : BorderSide.none,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.inventory,
                                  size: 40,
                                  color: isOutOfStock ? Colors.grey : Colors.green,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  product['name'],
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatPeso(price),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green[700],
                                  ),
                                ),
                                Text(
                                  '${_getText('Stock', 'Stock')}: $stock',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isOutOfStock ? Colors.red : Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (!isOutOfStock)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove, size: 20),
                                        onPressed: () => _updateQuantity(productId, -1),
                                        color: Colors.red,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                      Container(
                                        width: 30,
                                        alignment: Alignment.center,
                                        child: Text(
                                          '$qty',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.add, size: 20),
                                        onPressed: () => _updateQuantity(productId, 1),
                                        color: Colors.green,
                                        padding: EdgeInsets.zero,
                                        constraints: const BoxConstraints(),
                                      ),
                                    ],
                                  ),
                                if (isOutOfStock)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'OUT',
                                      style: TextStyle(color: Colors.white, fontSize: 10),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          // Bottom action buttons
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withAlpha(50),
                  blurRadius: 4,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _goToCart,
                    icon: const Icon(Icons.shopping_cart),
                    label: Text(_getText('To Cart', 'Sa Cart')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _directCheckout,
                    icon: const Icon(Icons.payment),
                    label: Text(_getText('Checkout', 'Magbayad')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.green,
                      side: const BorderSide(color: Colors.green),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}