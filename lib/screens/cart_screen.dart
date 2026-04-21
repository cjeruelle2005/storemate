import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class CartScreen extends StatefulWidget {
  final String language;
  final Map<int, int> quantities;
  final List<Map<String, dynamic>> products;
  final VoidCallback onCheckoutComplete;

  const CartScreen({
    super.key,
    required this.language,
    required this.quantities,
    required this.products,
    required this.onCheckoutComplete,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  late Map<int, int> _quantities;

  @override
  void initState() {
    super.initState();
    _quantities = Map<int, int>.from(widget.quantities);
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  void _showMessage(String msg) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  List<Map<String, dynamic>> get _cartItems {
    return widget.products.where((p) => _quantities.containsKey(p['id'])).map((p) {
      final qty = _quantities[p['id']]!;
      final price = (p['selling_price'] as num).toDouble();
      return {'product': p, 'quantity': qty, 'subtotal': price * qty};
    }).toList();
  }

  double get _totalAmount => _cartItems.fold(0, (sum, item) => sum + (item['subtotal'] as double));

  void _changeQuantity(Map<String, dynamic> product, int newQty) {
    if (newQty <= 0) {
      setState(() => _quantities.remove(product['id']));
    } else {
      final maxStock = (product['stock'] as num).toInt();
      if (newQty > maxStock) {
        _showMessage(_getText('Not enough stock', 'Kulang ang stock'));
        return;
      }
      setState(() => _quantities[product['id']] = newQty);
    }
  }

  void _deleteItem(Map<String, dynamic> product) {
    setState(() => _quantities.remove(product['id']));
    _showMessage(_getText('Item removed', 'Tinanggal ang item'));
  }

  void _saveCart() => _showMessage(_getText('Cart saved locally', 'Na-save ang cart'));

  Future<void> _checkout() async {
    final customerName = _customerNameController.text.trim();
    if (customerName.isEmpty) {
      _showMessage(_getText('Please enter customer name', 'Pakilagay ang pangalan ng customer'));
      return;
    }
    if (_cartItems.isEmpty) {
      _showMessage(_getText('Cart is empty', 'Walang laman ang cart'));
      return;
    }

    final paymentMethod = await _showPaymentMethodDialog();
    if (paymentMethod == null) return;

    int? customerId;
    if (paymentMethod == 'utang') {
      customerId = await _selectOrCreateCustomer();
      if (customerId == null) return;
    }

    try {
      final invoiceNumber = 'INV-${DateTime.now().millisecondsSinceEpoch}';
      final totalAmount = _totalAmount;
      double amountPaid = totalAmount;
      double changeAmount = 0;

      if (paymentMethod == 'cash') {
        final paid = await _showCashPaymentDialog(totalAmount);
        if (paid == null) return;
        amountPaid = paid;
        changeAmount = paid - totalAmount;
      }

      final saleId = await _db.insertSale(
        invoiceNumber: invoiceNumber,
        customerId: paymentMethod == 'utang' ? customerId : null,
        customerName: paymentMethod == 'utang' ? null : customerName,
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        totalAmount: totalAmount,
        discount: 0,
        finalAmount: totalAmount,
        paymentMethod: paymentMethod,
        amountPaid: amountPaid,
        changeAmount: changeAmount,
        profit: 0,
        notes: null,
      );

      double totalProfit = 0;
      for (var item in _cartItems) {
        final product = item['product'];
        final qty = item['quantity'] as int;
        final price = (product['selling_price'] as num).toDouble();
        final cost = (product['cost_price'] as num?)?.toDouble() ?? 0;
        final profit = (price - cost) * qty;
        totalProfit += profit;

        await _db.insertSaleItem(
          saleId: saleId,
          productId: product['id'],
          quantity: qty,
          unitPrice: price,
          totalPrice: price * qty,
          costPrice: cost,
        );

        final currentStock = (product['stock'] as num).toInt();
        final newStock = currentStock - qty;
        await _db.updateStock(product['id'], newStock);
      }

      await _db.updateSaleProfit(saleId, totalProfit);

      _showMessage(_getText('Sale completed!', 'Matagumpay ang benta!'));
      widget.onCheckoutComplete();
      Navigator.pop(context);
    } catch (e) {
      _showMessage(_getText('Error processing sale', 'Error sa pagproseso ng benta'));
    }
  }

  Future<String?> _showPaymentMethodDialog() async {
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Payment Method', 'Paraan ng Pagbabayad')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(leading: Icon(Icons.money), title: Text(_getText('Cash', 'Cash')), onTap: () => Navigator.pop(ctx, 'cash')),
            ListTile(leading: Icon(Icons.phone_android), title: Text(_getText('GCash', 'GCash')), onTap: () => Navigator.pop(ctx, 'gcash')),
            ListTile(leading: Icon(Icons.note), title: Text(_getText('Utang', 'Utang')), onTap: () => Navigator.pop(ctx, 'utang')),
          ],
        ),
      ),
    );
  }

  Future<double?> _showCashPaymentDialog(double total) async {
    final controller = TextEditingController();
    return showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Cash Payment', 'Cash na Bayad')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${_getText('Total', 'Kabuuan')}: ${formatPeso(total)}'),
            const SizedBox(height: 8),
            TextField(
              controller: controller,
              decoration: InputDecoration(
                labelText: _getText('Amount Paid', 'Halaga na Binayad'),
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.attach_money),
              ),
              keyboardType: TextInputType.number,
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () {
              final paid = double.tryParse(controller.text);
              if (paid == null || paid < total) {
                _showMessage(_getText('Insufficient payment', 'Kulang ang bayad'));
                return;
              }
              Navigator.pop(ctx, paid);
            },
            child: Text(_getText('Confirm', 'Kumpirma')),
          ),
        ],
      ),
    );
  }

  Future<int?> _selectOrCreateCustomer() async {
    final customers = await _db.getAllCustomers();
    return showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Select Customer', 'Pumili ng Customer')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (customers.isNotEmpty)
              ...customers.map((c) => ListTile(
                    title: Text(c['name']),
                    subtitle: Text('${_getText('Balance', 'Utang')}: ${formatPeso(c['balance'])}'),
                    onTap: () => Navigator.pop(ctx, c['id']),
                  )),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.person_add),
              title: Text(_getText('Add New Customer', 'Magdagdag ng Bagong Customer')),
              onTap: () async {
                final newId = await _showAddCustomerDialog(ctx);
                if (newId != null) Navigator.pop(ctx, newId);
              },
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin')))],
      ),
    );
  }

  Future<int?> _showAddCustomerDialog(BuildContext parentContext) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    return showDialog<int>(
      context: parentContext,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('New Customer', 'Bagong Customer')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: _getText('Name', 'Pangalan'))),
            TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: _getText('Phone', 'Telepono'))),
            TextField(controller: addressCtrl, decoration: InputDecoration(labelText: _getText('Address', 'Address'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final id = await _db.addCustomer(
                name,
                phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim(),
                address: addressCtrl.text.trim().isEmpty ? null : addressCtrl.text.trim(),
              );
              Navigator.pop(ctx, id);
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartItems = _cartItems;
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Cart', 'Cart')),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // Customer info section
          Padding(
            padding: const EdgeInsets.all(12),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _customerNameController,
                      decoration: InputDecoration(
                        labelText: _getText('Customer Name *', 'Pangalan ng Customer *'),
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descriptionController,
                      decoration: InputDecoration(
                        labelText: _getText('Description (Optional)', 'Paglalarawan (Opsyonal)'),
                        border: const OutlineInputBorder(),
                      ),
                      maxLines: 2,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_getText('Date', 'Petsa')}: ${DateFormat('MMM dd, yyyy hh:mm a').format(DateTime.now())}',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Cart items list
          Expanded(
            child: cartItems.isEmpty
                ? Center(
                    child: Text(_getText('Cart is empty', 'Walang laman ang cart')),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: cartItems.length,
                    itemBuilder: (context, index) {
                      final item = cartItems[index];
                      final product = item['product'];
                      final qty = item['quantity'];
                      final subtotal = item['subtotal'];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(product['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${_getText('Qty', 'Qty')}: $qty'),
                                  Text(formatPeso(subtotal), style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  OutlinedButton(
                                    onPressed: () => _changeQuantity(product, qty - 1),
                                    child: const Text('-'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    onPressed: () => _changeQuantity(product, qty + 1),
                                    child: const Text('+'),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () => _deleteItem(product),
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
          // Total and buttons
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.grey.withAlpha(50), blurRadius: 4, offset: const Offset(0, -2))],
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(_getText('Total', 'Kabuuan'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(formatPeso(_totalAmount), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saveCart,
                        icon: const Icon(Icons.save),
                        label: Text(_getText('Save', 'I-save')),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _checkout,
                        icon: const Icon(Icons.payment),
                        label: Text(_getText('Checkout', 'Magbayad')),
                        style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}