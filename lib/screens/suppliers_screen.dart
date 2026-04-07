import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class SuppliersScreen extends StatefulWidget {
  final String language;

  const SuppliersScreen({super.key, required this.language});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  List<Map<String, dynamic>> _suppliers = [];
  List<Map<String, dynamic>> _products = [];
  bool _isLoading = true;
  String _searchQuery = '';
  int? _selectedSupplierId;
  
  // Dialog controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _contactPersonController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();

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
      final suppliers = await _db.getAllSuppliers();
      final products = await _db.getAllProducts();
      
      setState(() {
        _suppliers = suppliers;
        _products = products;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading suppliers: $e');
      setState(() {
        _isLoading = false;
      });
      _showMessage(_getText('Error loading suppliers', 'Error sa pag-load ng supplier'));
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

  List<Map<String, dynamic>> get _filteredSuppliers {
    if (_searchQuery.isEmpty) return _suppliers;
    return _suppliers.where((supplier) {
      return supplier['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (supplier['contact_person']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
          (supplier['phone']?.toString().contains(_searchQuery) ?? false);
    }).toList();
  }

  List<Map<String, dynamic>> get _productsForSelectedSupplier {
    if (_selectedSupplierId == null) return [];
    return _products.where((product) {
      return product['supplier'] == _getSupplierName(_selectedSupplierId!);
    }).toList();
  }

  String _getSupplierName(int supplierId) {
    final supplier = _suppliers.firstWhere((s) => s['id'] == supplierId, orElse: () => {});
    return supplier['name'] ?? '';
  }

  void _clearForm() {
    _nameController.clear();
    _contactPersonController.clear();
    _phoneController.clear();
    _addressController.clear();
  }

  void _showAddSupplierDialog() {
    _clearForm();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Add Supplier', 'Magdagdag ng Supplier')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: _getText('Supplier Name', 'Pangalan ng Supplier'),
                  border: const OutlineInputBorder(),
                ),
                autofocus: true,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contactPersonController,
                decoration: InputDecoration(
                  labelText: _getText('Contact Person (Optional)', 'Taong Kontakin (Opsyonal)'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: _getText('Phone Number', 'Numero ng Telepono'),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: _getText('Address (Optional)', 'Address (Opsyonal)'),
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
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter supplier name', 'Pakilagay ang pangalan ng supplier'));
                return;
              }
              
              final phone = _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim();
              
              try {
                await _db.addSupplier(
                  name: name,
                  contactPerson: _contactPersonController.text.trim().isEmpty ? null : _contactPersonController.text.trim(),
                  phone: phone,
                  address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Supplier added successfully!', 'Matagumpay na naidagdag ang supplier!'));
                _loadData();
              } catch (e) {
                _showMessage(_getText('Error adding supplier', 'Error sa pagdagdag ng supplier'));
              }
            },
            child: Text(_getText('Add', 'Idagdag')),
          ),
        ],
      ),
    );
  }

  void _showEditSupplierDialog(Map<String, dynamic> supplier) {
    _nameController.text = supplier['name'];
    _contactPersonController.text = supplier['contact_person'] ?? '';
    _phoneController.text = supplier['phone'] ?? '';
    _addressController.text = supplier['address'] ?? '';
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Edit Supplier', 'Baguhin ang Supplier')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: _getText('Supplier Name', 'Pangalan ng Supplier'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _contactPersonController,
                decoration: InputDecoration(
                  labelText: _getText('Contact Person', 'Taong Kontakin'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: _getText('Phone Number', 'Numero ng Telepono'),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: _getText('Address', 'Address'),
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
              final name = _nameController.text.trim();
              if (name.isEmpty) {
                _showMessage(_getText('Please enter supplier name', 'Pakilagay ang pangalan ng supplier'));
                return;
              }
              
              try {
                await _db.updateSupplier(
                  id: supplier['id'],
                  name: name,
                  contactPerson: _contactPersonController.text.trim().isEmpty ? null : _contactPersonController.text.trim(),
                  phone: _phoneController.text.trim().isEmpty ? null : _phoneController.text.trim(),
                  address: _addressController.text.trim().isEmpty ? null : _addressController.text.trim(),
                );
                Navigator.pop(context);
                _showMessage(_getText('Supplier updated successfully!', 'Matagumpay na na-update ang supplier!'));
                _loadData();
              } catch (e) {
                _showMessage(_getText('Error updating supplier', 'Error sa pag-update ng supplier'));
              }
            },
            child: Text(_getText('Save', 'I-save')),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteSupplier(Map<String, dynamic> supplier) {
    // Check if supplier has products
    final hasProducts = _products.any((product) => product['supplier'] == supplier['name']);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Delete Supplier', 'Burahin ang Supplier')),
        content: Text(
          hasProducts
              ? _getText(
                  'Supplier "${supplier['name']}" has products associated with it. Deleting will remove the supplier from those products. Continue?',
                  'Ang supplier na "${supplier['name']}" ay may mga produkto. Ang pagbura ay tatanggalin ang supplier sa mga produktong iyon. Magpatuloy?',
                )
              : _getText(
                  'Are you sure you want to delete "${supplier['name']}"?',
                  'Sigurado ka bang gusto mong burahin ang "${supplier['name']}"?',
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
                await _db.deleteSupplier(supplier['id']);
                
                // Also remove supplier from products (set to null)
                final db = await _db.database;
                await db.update(
                  'products',
                  {'supplier': null},
                  where: 'supplier = ?',
                  whereArgs: [supplier['name']],
                );
                
                Navigator.pop(context);
                _showMessage(_getText('Supplier deleted successfully!', 'Matagumpay na nabura ang supplier!'));
                _loadData();
              } catch (e) {
                _showMessage(_getText('Error deleting supplier', 'Error sa pagbura ng supplier'));
              }
            },
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
  }

  void _showSupplierDetails(Map<String, dynamic> supplier) {
    final products = _products.where((p) => p['supplier'] == supplier['name']).toList();
    final totalPurchases = products.fold(0.0, (sum, p) => sum + ((p['cost_price'] ?? 0) * (p['stock'] ?? 0)));
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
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
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.business, color: Colors.green[700], size: 28),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          supplier['name'],
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (supplier['contact_person'] != null)
                          Text(
                            '${_getText('Contact', 'Kontak')}: ${supplier['contact_person']}',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              _buildDetailRow(
                Icons.phone,
                _getText('Phone', 'Telepono'),
                supplier['phone'] ?? _getText('Not provided', 'Walang ibinigay'),
              ),
              const SizedBox(height: 8),
              _buildDetailRow(
                Icons.location_on,
                _getText('Address', 'Address'),
                supplier['address'] ?? _getText('Not provided', 'Walang ibinigay'),
              ),
              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 8),
              Text(
                _getText('Products from this supplier', 'Mga produkto mula sa supplier na ito'),
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              if (products.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Center(
                    child: Text(
                      _getText('No products from this supplier', 'Walang produkto mula sa supplier na ito'),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.green[100],
                          child: Text(
                            (index + 1).toString(),
                            style: TextStyle(color: Colors.green[700]),
                          ),
                        ),
                        title: Text(product['name']),
                        subtitle: Text(
                          '${_getText('Stock', 'Stock')}: ${product['stock']} | ${_getText('Cost', 'Presyo')}: ${_formatPeso(product['cost_price'] ?? 0)}',
                        ),
                        trailing: Text(
                          _formatPeso((product['cost_price'] ?? 0) * (product['stock'] ?? 0)),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _getText('Total Inventory Value', 'Kabuuang Halaga ng Imbentaryo'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _formatPeso(totalPurchases),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
          width: 80,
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
    final filteredSuppliers = _filteredSuppliers;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            title: Text(_getText('Suppliers', 'Supplier')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            actions: [
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showAddSupplierDialog,
                tooltip: _getText('Add Supplier', 'Magdagdag ng Supplier'),
              ),
            ],
          ),

          // Search Bar
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverToBoxAdapter(
              child: TextField(
                decoration: InputDecoration(
                  hintText: _getText('Search suppliers...', 'Maghanap ng supplier...'),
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

          // Summary Card
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverToBoxAdapter(
              child: Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildSummaryItem(
                        label: _getText('Total Suppliers', 'Kabuuang Supplier'),
                        value: _suppliers.length.toString(),
                        icon: Icons.business,
                        color: Colors.blue,
                      ),
                      Container(
                        width: 1,
                        height: 40,
                        color: Colors.grey[300],
                      ),
                      _buildSummaryItem(
                        label: _getText('Total Products', 'Kabuuang Produkto'),
                        value: _products.length.toString(),
                        icon: Icons.inventory,
                        color: Colors.green,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Suppliers List
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (filteredSuppliers.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.business, size: 64, color: Colors.grey[400]),
                    const SizedBox(height: 16),
                    Text(
                      _getText('No suppliers found.', 'Walang nakitang supplier.'),
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getText('Tap the + button to add your first supplier.', 'Pindutin ang + button para magdagdag ng supplier.'),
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
                    final supplier = filteredSuppliers[index];
                    final productCount = _products.where((p) => p['supplier'] == supplier['name']).length;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      elevation: 2,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: InkWell(
                        onTap: () => _showSupplierDetails(supplier),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.green[100],
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(Icons.business, color: Colors.green[700], size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          supplier['name'],
                                          style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (supplier['contact_person'] != null)
                                          Text(
                                            supplier['contact_person'],
                                            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue[100],
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$productCount ${_getText('products', 'produkto')}',
                                      style: TextStyle(fontSize: 11, color: Colors.blue[800]),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              if (supplier['phone'] != null && supplier['phone'].toString().isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    children: [
                                      Icon(Icons.phone, size: 14, color: Colors.grey[500]),
                                      const SizedBox(width: 6),
                                      Text(
                                        supplier['phone'],
                                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                      ),
                                    ],
                                  ),
                                ),
                              if (supplier['address'] != null && supplier['address'].toString().isNotEmpty)
                                Row(
                                  children: [
                                    Icon(Icons.location_on, size: 14, color: Colors.grey[500]),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        supplier['address'],
                                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _showEditSupplierDialog(supplier),
                                    icon: const Icon(Icons.edit, size: 16),
                                    label: Text(_getText('Edit', 'Baguhin')),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton.icon(
                                    onPressed: () => _confirmDeleteSupplier(supplier),
                                    icon: const Icon(Icons.delete, size: 16, color: Colors.red),
                                    label: Text(_getText('Delete', 'Burahin')),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.red,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: filteredSuppliers.length,
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddSupplierDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 24),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: Colors.grey[600]),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}