import 'package:flutter/material.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class StockAdjustmentScreen extends StatefulWidget {
  final String language;
  const StockAdjustmentScreen({super.key, required this.language});

  @override
  State<StockAdjustmentScreen> createState() => _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends State<StockAdjustmentScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _products = [];
  Map<String, dynamic>? _selectedProduct;
  int _adjustmentQuantity = 0;
  String _adjustmentType = 'damaged'; // damaged, expired, inventory
  final TextEditingController _notesController = TextEditingController();
  bool _isLoading = true;
  bool _isSubmitting = false;

  final List<String> _adjustmentTypes = ['damaged', 'expired', 'inventory'];
  final Map<String, String> _adjustmentTypeLabels = {
    'damaged': 'Damaged',
    'expired': 'Expired',
    'inventory': 'Inventory Count',
  };
  final Map<String, String> _adjustmentTypeLabelsTl = {
    'damaged': 'Nasira',
    'expired': 'Nag-expire',
    'inventory': 'Bilang ng Imbentaryo',
  };

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final products = await _db.getAllProducts();
      setState(() {
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading products', 'Error sa pag-load ng produkto'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  
  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _submitAdjustment() async {
    if (_selectedProduct == null) {
      _showMessage(_getText('Please select a product', 'Pumili ng produkto'));
      return;
    }
    if (_adjustmentQuantity == 0) {
      _showMessage(_getText('Please enter a quantity', 'Maglagay ng dami'));
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final productId = _selectedProduct!['id'];
      final currentStock = _selectedProduct!['stock'] as int;
      int newStock;
      String adjustmentNote;

      switch (_adjustmentType) {
        case 'damaged':
        case 'expired':
          // Reduce stock for damaged/expired
          if (_adjustmentQuantity > currentStock) {
            _showMessage(_getText('Cannot adjust more than current stock', 'Hindi maaaring lumampas sa kasalukuyang stock'));
            setState(() => _isSubmitting = false);
            return;
          }
          newStock = currentStock - _adjustmentQuantity;
          adjustmentNote = '$_adjustmentType: $_adjustmentQuantity units. ${_notesController.text.trim()}';
          break;
        case 'inventory':
          // For inventory count, set exact stock (positive or negative change)
          newStock = _adjustmentQuantity;
          final change = newStock - currentStock;
          adjustmentNote = 'inventory adjustment: changed from $currentStock to $newStock (${change >= 0 ? '+' : ''}$change). ${_notesController.text.trim()}';
          break;
        default:
          newStock = currentStock;
          adjustmentNote = '';
      }

      // Update stock
      await _db.updateStock(productId, newStock);
      
      // Log adjustment in restock_history? We'll use restock_history with negative quantity to indicate loss.
      // Alternatively, create a separate stock_adjustments table. For simplicity, we'll add to restock_history with negative quantity.
      // But restock_history expects positive quantity. We'll add a separate table.
      // I'll assume you will create a `stock_adjustments` table. For now, just update stock and show message.
      
      // TODO: Insert into stock_adjustments table if you create one.
      
      _showMessage(_getText('Stock adjusted successfully!', 'Matagumpay na na-adjust ang stock!'));
      
      // Refresh product list and clear selection
      await _loadProducts();
      setState(() {
        _selectedProduct = null;
        _adjustmentQuantity = 0;
        _notesController.clear();
        _adjustmentType = 'damaged';
      });
    } catch (e) {
      _showMessage(_getText('Error adjusting stock', 'Error sa pag-adjust ng stock'));
    } finally {
      setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Stock Adjustment', 'Pag-aayos ng Stock')),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product selection dropdown
                  DropdownButtonFormField<Map<String, dynamic>>(
                    value: _selectedProduct,
                    decoration: InputDecoration(
                      labelText: _getText('Select Product', 'Pumili ng Produkto'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: _products.map((product) {
                      return DropdownMenuItem(
                        value: product,
                        child: Text('${product['name']} (${_getText('Stock', 'Stock')}: ${product['stock']})'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedProduct = value;
                        // Reset quantity when product changes
                        _adjustmentQuantity = 0;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Adjustment type selection
                  Text(
                    _getText('Adjustment Type', 'Uri ng Pag-aayos'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _adjustmentTypes.map((type) {
                      final isSelected = _adjustmentType == type;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(_getText(_adjustmentTypeLabels[type]!, _adjustmentTypeLabelsTl[type]!)),
                            selected: isSelected,
                            onSelected: (_) => setState(() => _adjustmentType = type),
                            backgroundColor: Colors.grey[200],
                            selectedColor: Colors.green,
                            labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.black),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  
                  // Quantity input
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: _adjustmentType == 'inventory'
                          ? _getText('New Stock Quantity', 'Bagong Dami ng Stock')
                          : _getText('Quantity to Remove', 'Dami na Tatanggalin'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calculate),
                        onPressed: () {
                          // Optional: show quick calculator or info
                        },
                      ),
                    ),
                    onChanged: (value) {
                      setState(() {
                        _adjustmentQuantity = int.tryParse(value) ?? 0;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  
                  // Notes
                  TextField(
                    controller: _notesController,
                    decoration: InputDecoration(
                      labelText: _getText('Notes (Optional)', 'Paalala (Opsyonal)'),
                      hintText: _adjustmentType == 'damaged'
                          ? _getText('e.g., Broken bottles', 'hal. Basag na bote')
                          : _adjustmentType == 'expired'
                              ? _getText('e.g., Expired on Jan 2025', 'hal. Nag-expire noong Ene 2025')
                              : _getText('e.g., Physical count difference', 'hal. Pagkakaiba ng bilang'),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  
                  // Preview of new stock
                  if (_selectedProduct != null && _adjustmentQuantity > 0)
                    Card(
                      color: Colors.grey[100],
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            Text(
                              _getText('Adjustment Preview', 'Preview ng Pag-aayos'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_getText('Current Stock', 'Kasalukuyang Stock')),
                                Text('${_selectedProduct!['stock']}'),
                              ],
                            ),
                            if (_adjustmentType == 'inventory')
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_getText('New Stock', 'Bagong Stock')),
                                  Text('$_adjustmentQuantity', style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              )
                            else
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_getText('New Stock', 'Bagong Stock')),
                                  Text('${(_selectedProduct!['stock'] as int) - _adjustmentQuantity}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  
                  // Submit button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitAdjustment,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: _isSubmitting
                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text(_getText('Apply Adjustment', 'Ilapat ang Pag-aayos')),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}