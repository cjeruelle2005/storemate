import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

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
    setState(() {
      _isLoading = true;
    });

    try {
      final products = await _db.getAllProducts();
      
      // Extract unique categories
      Set<String> categorySet = {'All'};
      for (var product in products) {
        if (product['category'] != null && product['category'].toString().isNotEmpty) {
          categorySet.add(product['category'].toString());
        }
      }
      
      setState(() {
        _products = products;
        _categories = categorySet.toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading products: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading products', 'Error sa pag-load ng produkto'));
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

  List<Map<String, dynamic>> get _filteredProducts {
    var filtered = _products;
    
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) {
        return product['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }
    
    if (_selectedCategory != 'All') {
      filtered = filtered.where((product) {
        return product['category'] == _selectedCategory;
      }).toList();
    }
    
    return filtered;
  }

  void _showAddProductDialog() {
    final nameController = TextEditingController();
    final categoryController = TextEditingController();
    final costPriceController = TextEditingController();
    final sellingPriceController = TextEditingController();
    final stockController = TextEditingController();
    final reorderLevelController = TextEditingController();
    final supplierController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Add Product', 'Magdagdag ng Produkto')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: _getText('Product Name', 'Pangalan ng Produkto'),
                  border: const OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(
                  labelText: _getText('Category', 'Kategorya'),
                  hintText: _getText('e.g., Noodles, Canned, Drinks', 'hal. Noodles, De-lata, Inumin'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: costPriceController,
                      decoration: InputDecoration(
                        labelText: _getText('Cost Price (₱)', 'Presyo ng Supplier (₱)'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: sellingPriceController,
                      decoration: InputDecoration(
                        labelText: _getText('Selling Price (₱)', 'Presyo ng Benta (₱)'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockController,
                      decoration: InputDecoration(
                        labelText: _getText('Stock', 'Stock'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: reorderLevelController,
                      decoration: InputDecoration(
                        labelText: _getText('Reorder Level', 'Reorder Level'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: supplierController,
                decoration: InputDecoration(
                  labelText: _getText('Supplier (Optional)', 'Supplier (Opsyonal)'),
                  border: const OutlineInputBorder(),
                ),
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
              final name = nameController.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter product name', 'Pakilagay ang pangalan ng produkto'));
                return;
              }
              
              final costPrice = double.tryParse(costPriceController.text) ?? 0;
              final sellingPrice = double.tryParse(sellingPriceController.text) ?? 0;
              final stock = int.tryParse(stockController.text) ?? 0;
              final reorderLevel = int.tryParse(reorderLevelController.text) ?? 5;
              
              try {
                await _db.addProduct(
                  name: name,
                  category: categoryController.text.trim().isEmpty ? null : categoryController.text.trim(),
                  costPrice: costPrice,
                  sellingPrice: sellingPrice,
                  stock: stock,
                  reorderLevel: reorderLevel,
                  supplier: supplierController.text.trim().isEmpty ? null : supplierController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Product added successfully!', 'Matagumpay na naidagdag ang produkto!'));
                _loadProducts();
              } catch (e) {
                _showMessage(_getText('Error adding product', 'Error sa pagdagdag ng produkto'));
              }
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  void _showEditProductDialog(Map<String, dynamic> product) {
    final nameController = TextEditingController(text: product['name']);
    final categoryController = TextEditingController(text: product['category'] ?? '');
    final costPriceController = TextEditingController(text: (product['cost_price'] ?? 0).toString());
    final sellingPriceController = TextEditingController(text: (product['selling_price'] ?? 0).toString());
    final stockController = TextEditingController(text: (product['stock'] ?? 0).toString());
    final reorderLevelController = TextEditingController(text: (product['reorder_level'] ?? 5).toString());
    final supplierController = TextEditingController(text: product['supplier'] ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Edit Product', 'Baguhin ang Produkto')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: _getText('Product Name', 'Pangalan ng Produkto'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: categoryController,
                decoration: InputDecoration(
                  labelText: _getText('Category', 'Kategorya'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: costPriceController,
                      decoration: InputDecoration(
                        labelText: _getText('Cost Price (₱)', 'Presyo ng Supplier (₱)'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: sellingPriceController,
                      decoration: InputDecoration(
                        labelText: _getText('Selling Price (₱)', 'Presyo ng Benta (₱)'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: stockController,
                      decoration: InputDecoration(
                        labelText: _getText('Stock', 'Stock'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: reorderLevelController,
                      decoration: InputDecoration(
                        labelText: _getText('Reorder Level', 'Reorder Level'),
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: supplierController,
                decoration: InputDecoration(
                  labelText: _getText('Supplier', 'Supplier'),
                  border: const OutlineInputBorder(),
                ),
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
              final name = nameController.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter product name', 'Pakilagay ang pangalan ng produkto'));
                return;
              }
              
              final costPrice = double.tryParse(costPriceController.text) ?? 0;
              final sellingPrice = double.tryParse(sellingPriceController.text) ?? 0;
              final stock = int.tryParse(stockController.text) ?? 0;
              final reorderLevel = int.tryParse(reorderLevelController.text) ?? 5;
              
              try {
                await _db.updateProduct(
                  id: product['id'],
                  name: name,
                  category: categoryController.text.trim().isEmpty ? null : categoryController.text.trim(),
                  costPrice: costPrice,
                  sellingPrice: sellingPrice,
                  stock: stock,
                  reorderLevel: reorderLevel,
                  supplier: supplierController.text.trim().isEmpty ? null : supplierController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Product updated successfully!', 'Matagumpay na na-update ang produkto!'));
                _loadProducts();
              } catch (e) {
                _showMessage(_getText('Error updating product', 'Error sa pag-update ng produkto'));
              }
            },
            child: Text(_getText('Save', 'I-save')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteProduct(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Delete Product', 'Burahin ang Produkto')),
        content: Text(
          _getText(
            'Are you sure you want to delete "${product['name']}"? This cannot be undone.',
            'Sigurado ka bang gusto mong burahin ang "${product['name']}"? Hindi na ito maaaring ibalik.',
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
                await _db.deleteProduct(product['id']);
                Navigator.pop(context);
                _showMessage(_getText('Product deleted successfully!', 'Matagumpay na nabura ang produkto!'));
                _loadProducts();
              } catch (e) {
                _showMessage(_getText('Error deleting product', 'Error sa pagbura ng produkto'));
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
    final filteredProducts = _filteredProducts;
    final lowStockCount = filteredProducts.where((p) => (p['stock'] as int) <= (p['reorder_level'] as int)).length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Products', 'Tinda')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              if (lowStockCount > 0)
                Stack(
                  children: [
                    const Icon(Icons.warning_amber_rounded, color: Colors.amber),
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          lowStockCount.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showAddProductDialog,
                tooltip: _getText('Add Product', 'Magdagdag ng Tinda'),
              ),
            ],
          ),

          // Search Bar
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: TextField(
                decoration: InputDecoration(
                  hintText: _getText('Search products...', 'Maghanap ng produkto...'),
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
            ),
          ),

          // Category Filter
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: SizedBox(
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
            ),
          ),

          // Products List
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredProducts.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.inventory, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _getText('No products found.', 'Walang nakitang produkto.'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getText('Tap the + button to add your first product.', 'Pindutin ang + button para magdagdag ng produkto.'),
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
                    final product = filteredProducts[index];
                    final stock = product['stock'] as int;
                    final reorderLevel = product['reorder_level'] as int;
                    final isLowStock = stock <= reorderLevel;
                    final costPrice = product['cost_price'] as double? ?? 0;
                    final sellingPrice = product['selling_price'] as double? ?? 0;
                    final profit = sellingPrice - costPrice;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        onTap: () => _showEditProductDialog(product),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      product['name'],
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  if (isLowStock)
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
                                        _getText('LOW STOCK', 'KONTI NA'),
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
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getText('Cost Price', 'Presyo ng Supplier'),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        Text(
                                          _formatPeso(costPrice),
                                          style: const TextStyle(fontSize: 14),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getText('Selling Price', 'Presyo ng Benta'),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        Text(
                                          _formatPeso(sellingPrice),
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getText('Profit', 'Kita'),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        Text(
                                          _formatPeso(profit),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: profit > 0 ? Colors.green : Colors.red,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getText('Stock', 'Stock'),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        Text(
                                          stock.toString(),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: isLowStock ? Colors.red : Colors.green,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _getText('Reorder Level', 'Reorder Level'),
                                          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                                        ),
                                        Text(reorderLevel.toString()),
                                      ],
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: () => _confirmDeleteProduct(product),
                                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                                    tooltip: _getText('Delete', 'Burahin'),
                                  ),
                                ],
                              ),
                              if (product['supplier'] != null && product['supplier'].toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    '${_getText('Supplier', 'Supplier')}: ${product['supplier']}',
                                    style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: filteredProducts.length,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}