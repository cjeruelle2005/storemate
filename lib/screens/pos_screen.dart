import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class PosScreen extends StatefulWidget {
  final String language;

  const PosScreen({super.key, required this.language});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _cart = [];
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _filteredProducts = [];
  
  bool _isLoading = true;
  String _searchQuery = '';
  String _selectedCategory = 'All';
  List<String> _categories = ['All'];
  
  final TextEditingController _paymentController = TextEditingController();
  String _selectedPaymentMethod = 'cash';
  List<Map<String, dynamic>> _customers = [];
  int? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });
    
    try {
      final products = await _db.getAllProducts();
      final customers = await _db.getAllCustomers();
      
      Set<String> categorySet = {'All'};
      for (var product in products) {
        if (product['category'] != null && product['category'].toString().isNotEmpty) {
          categorySet.add(product['category'].toString());
        }
      }
      
      setState(() {
        _products = products;
        _filteredProducts = products;
        _customers = customers;
        _categories = categorySet.toList();
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading POS data: $e');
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

  void _addToCart(Map<String, dynamic> product) {
    final stock = (product['stock'] as num?)?.toInt() ?? 0;
    if (stock <= 0) {
      _showMessage(_getText('Product out of stock', 'Walang stock ang produkto'));
      return;
    }
    
    setState(() {
      int existingIndex = _cart.indexWhere((item) => item['id'] == product['id']);
      
      if (existingIndex != -1) {
        int currentQty = (_cart[existingIndex]['quantity'] as num).toInt();
        if (currentQty + 1 <= stock) {
          _cart[existingIndex]['quantity'] = currentQty + 1;
          _cart[existingIndex]['total'] = 
              (_cart[existingIndex]['quantity'] as num).toInt() * (_cart[existingIndex]['price'] as double);
        } else {
          _showMessage(_getText('Not enough stock', 'Kulang ang stock'));
        }
      } else {
        _cart.add({
          'id': product['id'],
          'name': product['name'],
          'price': product['selling_price'] as double? ?? 0,
          'quantity': 1,
          'total': product['selling_price'] as double? ?? 0,
          'stock': stock,
        });
      }
    });
    
    _showMessage(_getText('Added to cart', 'Idinagdag sa cart'));
  }

  void _updateQuantity(int index, int change) {
    setState(() {
      int currentQty = (_cart[index]['quantity'] as num).toInt();
      int newQuantity = currentQty + change;
      int maxStock = (_cart[index]['stock'] as num).toInt();
      
      if (newQuantity <= 0) {
        _cart.removeAt(index);
      } else if (newQuantity <= maxStock) {
        _cart[index]['quantity'] = newQuantity;
        _cart[index]['total'] = newQuantity * (_cart[index]['price'] as double);
      } else {
        _showMessage(_getText('Not enough stock', 'Kulang ang stock'));
      }
    });
  }

  void _removeFromCart(int index) {
    setState(() {
      _cart.removeAt(index);
    });
  }

  double get _cartTotal {
    double total = 0;
    for (var item in _cart) {
      total += (item['total'] as double);
    }
    return total;
  }

  Future<void> _processSale() async {
    if (_cart.isEmpty) {
      _showMessage(_getText('Cart is empty', 'Walang laman ang cart'));
      return;
    }

    if (_selectedPaymentMethod == 'cash') {
      double payment = double.tryParse(_paymentController.text) ?? 0;
      if (payment < _cartTotal) {
        _showMessage(_getText('Insufficient payment', 'Kulang ang bayad'));
        return;
      }
    }

    if (_selectedPaymentMethod == 'utang' && _selectedCustomerId == null) {
      _showMessage(_getText('Please select a customer', 'Pumili ng customer'));
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      String invoiceNumber = 'INV-${DateTime.now().millisecondsSinceEpoch}';
      double totalAmount = _cartTotal;
      double amountPaid = _selectedPaymentMethod == 'cash' 
          ? double.tryParse(_paymentController.text) ?? totalAmount 
          : totalAmount;
      double changeAmount = _selectedPaymentMethod == 'cash' 
          ? amountPaid - totalAmount 
          : 0;

      int saleId = await _db.insertSale(
        invoiceNumber: invoiceNumber,
        customerId: _selectedPaymentMethod == 'utang' ? _selectedCustomerId : null,
        totalAmount: totalAmount,
        discount: 0,
        finalAmount: totalAmount,
        paymentMethod: _selectedPaymentMethod,
        amountPaid: amountPaid,
        changeAmount: changeAmount,
        profit: 0,
        notes: null,
      );

      double totalProfit = 0;
      for (var item in _cart) {
        // Get product safely
        final product = await _db.getProduct(item['id']);
        
        // Safe extraction of values
        double costPrice = 0;
        int currentStock = 0;
        
        if (product != null) {
          costPrice = (product['cost_price'] as num?)?.toDouble() ?? 0;
          currentStock = (product['stock'] as num?)?.toInt() ?? 0;
        }
        
        int quantity = (item['quantity'] as num).toInt();
        double price = (item['price'] as num).toDouble();
        double total = (item['total'] as num).toDouble();
        
        double profit = (price - costPrice) * quantity;
        totalProfit += profit;

        await _db.insertSaleItem(
          saleId: saleId,
          productId: item['id'],
          quantity: quantity,
          unitPrice: price,
          totalPrice: total,
          costPrice: costPrice,
        );

        int newStock = currentStock - quantity;
        await _db.updateStock(item['id'], newStock);
      }

      await _db.updateSaleProfit(saleId, totalProfit);

      if (_selectedPaymentMethod == 'utang' && _selectedCustomerId != null) {
        await _db.addUtang(_selectedCustomerId!, totalAmount);
      }

      setState(() {
        _cart.clear();
        _paymentController.clear();
        _selectedCustomerId = null;
      });

      await _loadData();
      
      _showMessage(_getText('Sale completed!', 'Matagumpay ang benta!'));
      _showReceiptDialog(invoiceNumber, totalAmount, totalProfit);
      
    } catch (e) {
      print('Error processing sale: $e');
      _showMessage(_getText('Error processing sale', 'Error sa pagproseso ng benta'));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showReceiptDialog(String invoiceNumber, double totalAmount, double profit) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Receipt', 'Resibo')),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Center(
                child: Icon(Icons.store, size: 48, color: Colors.green),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _getText('TinderoOS', 'TinderoOS'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
              ),
              const Divider(),
              Text('${_getText('Invoice', 'Invoice')}: $invoiceNumber'),
              Text('${_getText('Date', 'Petsa')}: ${DateFormat('MMM dd, yyyy hh:mm a').format(DateTime.now())}'),
              const Divider(),
              Text(_getText('Items', 'Mga Produkto'), style: const TextStyle(fontWeight: FontWeight.bold)),
              ..._cart.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${(item['quantity'] as num).toInt()}x ${item['name']}'),
                    Text(_formatPeso((item['total'] as num).toDouble())),
                  ],
                ),
              )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_getText('Total', 'Kabuuan'), style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(_formatPeso(totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  _getText('Thank you!', 'Salamat!'),
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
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

  void _showCheckoutDialog() {
    if (_cart.isEmpty) {
      _showMessage(_getText('Cart is empty', 'Walang laman ang cart'));
      return;
    }
    
    _paymentController.clear();
    _selectedPaymentMethod = 'cash';
    _selectedCustomerId = null;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          double paymentAmount = double.tryParse(_paymentController.text) ?? 0;
          double change = paymentAmount - _cartTotal;
          
          return AlertDialog(
            title: Text(_getText('Checkout', 'Magbayad')),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _getText('Total Amount', 'Kabuuang Halaga'),
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          Text(
                            _formatPeso(_cartTotal),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _getText('Payment Method', 'Paraan ng Pagbabayad'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _buildPaymentMethodChip('cash', 'Cash', Icons.money, setDialogState),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildPaymentMethodChip('gcash', 'GCash', Icons.phone_android, setDialogState),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _buildPaymentMethodChip('utang', 'Utang', Icons.note, setDialogState),
                        ),
                      ],
                    ),
                    if (_selectedPaymentMethod == 'utang') ...[
                      const SizedBox(height: 16),
                      DropdownButtonFormField<int>(
                        value: _selectedCustomerId,
                        decoration: InputDecoration(
                          labelText: _getText('Select Customer', 'Pumili ng Customer'),
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<int>(
                            value: null,
                            child: Text('Select customer...'),
                          ),
                          ..._customers.map((customer) {
                            return DropdownMenuItem<int>(
                              value: customer['id'],
                              child: Text('${customer['name']} (${_formatPeso(customer['balance'])})'),
                            );
                          }),
                        ],
                        onChanged: (value) {
                          setDialogState(() {
                            _selectedCustomerId = value;
                          });
                        },
                      ),
                    ],
                    if (_selectedPaymentMethod == 'cash') ...[
                      const SizedBox(height: 16),
                      TextField(
                        controller: _paymentController,
                        decoration: InputDecoration(
                          labelText: _getText('Amount Paid', 'Halaga na Binayad'),
                          border: const OutlineInputBorder(),
                          prefixIcon: const Icon(Icons.attach_money),
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (value) {
                          setDialogState(() {});
                        },
                      ),
                      if (paymentAmount > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            '${_getText('Change', 'Sukli')}: ${_formatPeso(change)}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: change >= 0 ? Colors.green : Colors.red,
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_getText('Cancel', 'Kanselahin')),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  _processSale();
                },
                child: Text(_getText('Confirm', 'Kumpirma')),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPaymentMethodChip(String method, String label, IconData icon, StateSetter setDialogState) {
    bool isSelected = _selectedPaymentMethod == method;
    return FilterChip(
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
        setDialogState(() {
          _selectedPaymentMethod = method;
        });
      },
      backgroundColor: Colors.grey[200],
      selectedColor: Colors.green,
      labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          AppBar(
            title: Text(_getText('Point of Sale', 'Benta')),
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadData,
              ),
            ],
          ),
          
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: _getText('Search product...', 'Maghanap ng produkto...'),
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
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
          
          Expanded(
            flex: 3,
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
                          return _buildProductCard(product);
                        },
                      ),
          ),
          
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _getText('Cart', 'Cart'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_cart.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _cart.clear();
                            });
                          },
                          child: Text(
                            _getText('Clear', 'Burahin'),
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                    ],
                  ),
                ),
                
                Container(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: _cart.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(32),
                          child: Center(
                            child: Text(
                              _getText('Cart is empty', 'Walang laman ang cart'),
                              style: TextStyle(color: Colors.grey[500]),
                            ),
                          ),
                        )
                      : ListView.builder(
                          shrinkWrap: true,
                          itemCount: _cart.length,
                          itemBuilder: (context, index) {
                            final item = _cart[index];
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                backgroundColor: Colors.green[100],
                                child: Text(
                                  (item['quantity'] as num).toInt().toString(),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(item['name']),
                              subtitle: Text('${_formatPeso((item['price'] as num).toDouble())} each'),
                              trailing: SizedBox(
                                width: 120,
                                child: Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove, size: 20),
                                      onPressed: () => _updateQuantity(index, -1),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                    Text(
                                      (item['quantity'] as num).toInt().toString(),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add, size: 20),
                                      onPressed: () => _updateQuantity(index, 1),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                                      onPressed: () => _removeFromCart(index),
                                      constraints: const BoxConstraints(),
                                      padding: EdgeInsets.zero,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    border: Border(
                      top: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _getText('Total', 'Kabuuan'),
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                          Text(
                            _formatPeso(_cartTotal),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: _cart.isEmpty ? null : _showCheckoutDialog,
                        icon: const Icon(Icons.payment),
                        label: Text(_getText('Checkout', 'Magbayad')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(Map<String, dynamic> product) {
    int stock = (product['stock'] as num?)?.toInt() ?? 0;
    bool isOutOfStock = stock <= 0;
    double sellingPrice = (product['selling_price'] as num?)?.toDouble() ?? 0;
    
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: isOutOfStock ? null : () => _addToCart(product),
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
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
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isOutOfStock ? Colors.grey : Colors.black,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatPeso(sellingPrice),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[700],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_getText('Stock', 'Stock')}: $stock',
                    style: TextStyle(
                      fontSize: 11,
                      color: isOutOfStock ? Colors.red : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            if (isOutOfStock)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Transform.rotate(
                      angle: -0.5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        color: Colors.red,
                        child: Text(
                          _getText('OUT OF STOCK', 'WALANG STOCK'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}