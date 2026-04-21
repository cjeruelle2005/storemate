import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class HomeScreen extends StatefulWidget {
  final String language;
  final Function(int)? onNavigate;
  const HomeScreen({super.key, required this.language, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  double _totalUtang = 0;
  double _todaySales = 0;
  double _todayProfit = 0;
  int _lowStockCount = 0;
  int _totalProducts = 0;
  int _totalCustomers = 0;
  List<Map<String, dynamic>> _recentSales = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final totalUtang = await _db.getTotalUtang();
      final todaySales = await _db.getTodaySales();
      final todayProfit = await _db.getTodayProfit();
      final lowStock = await _db.getLowStockItems();
      final allProducts = await _db.getAllProducts();
      final allCustomers = await _db.getAllCustomers();
      final allSales = await _db.getAllSales();
      final recent = allSales.take(5).toList();

      setState(() {
        _totalUtang = totalUtang;
        _todaySales = todaySales;
        _todayProfit = todayProfit;
        _lowStockCount = lowStock.length;
        _totalProducts = allProducts.length;
        _totalCustomers = allCustomers.length;
        _recentSales = recent;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading dashboard: $e');
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  String _getText(String en, String tl) {
    return widget.language == 'en' ? en : tl;
  }

  void _navigateToTab(int index) {
    if (widget.onNavigate != null) {
      widget.onNavigate!(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              title: Text(_getText('Dashboard', 'Dashboard')),
              floating: true,
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              actions: [
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _loadDashboardData,
                  tooltip: _getText('Refresh', 'I-refresh'),
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_errorMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.red[100],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error, color: Colors.red[700]),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(color: Colors.red[900]),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    // Welcome Card with gradient
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Colors.green.shade700, Colors.green.shade500],
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getText(
                                'Good day, Store Owner!',
                                'Magandang araw, May-ari ng Tindahan!',
                              ),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _getText(
                                'Here is your store summary.',
                                'Ito ang buod ng iyong tindahan.',
                              ),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Total Utang', 'Kabuuang Utang'),
                            value: formatPeso(_totalUtang),
                            icon: Icons.people,
                            color: Colors.red,
                            onTap: () => _navigateToTab(3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: _getText("Today's Sales", 'Benta Ngayon'),
                            value: formatPeso(_todaySales),
                            icon: Icons.receipt,
                            color: Colors.blue,
                            onTap: () => _navigateToTab(4),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: _getText("Today's Profit", 'Kita Ngayon'),
                            value: formatPeso(_todayProfit),
                            icon: Icons.trending_up,
                            color: Colors.green,
                            onTap: () => _navigateToTab(4),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Low Stock', 'Konti na lang'),
                            value: _lowStockCount.toString(),
                            icon: Icons.warning,
                            color: Colors.orange,
                            onTap: () => _navigateToTab(2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Products', 'Produkto'),
                            value: _totalProducts.toString(),
                            icon: Icons.inventory,
                            color: Colors.purple,
                            onTap: () => _navigateToTab(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Customers', 'Customer'),
                            value: _totalCustomers.toString(),
                            icon: Icons.people_outline,
                            color: Colors.teal,
                            onTap: () => _navigateToTab(3),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      _getText('Recent Transactions', 'Kamakailang Transaksyon'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_recentSales.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(32),
                        alignment: Alignment.center,
                        child: Text(
                          _getText('No recent transactions', 'Walang kamakailang transaksyon'),
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      )
                    else
                      ..._recentSales.map((sale) => _buildRecentTransactionTile(sale)),
                    const SizedBox(height: 24),
                    Text(
                      _getText('Quick Actions', 'Mabilis na Aksyon'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.5,
                      children: [
                        _buildActionCard(
                          icon: Icons.shopping_cart,
                          title: _getText('Point of Sale', 'Benta'),
                          color: Colors.green,
                          onTap: () => _navigateToTab(1),
                        ),
                        _buildActionCard(
                          icon: Icons.add_business,
                          title: _getText('Add Product', 'Magdagdag ng Tinda'),
                          color: Colors.blue,
                          onTap: () => _navigateToTab(2),
                        ),
                        _buildActionCard(
                          icon: Icons.person_add,
                          title: _getText('Add Customer', 'Magdagdag ng Customer'),
                          color: Colors.orange,
                          onTap: () => _navigateToTab(3),
                        ),
                        _buildActionCard(
                          icon: Icons.payment,
                          title: _getText('Record Payment', 'Mag-record ng Bayad'),
                          color: Colors.purple,
                          onTap: () => _navigateToTab(3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 80),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: color,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentTransactionTile(Map<String, dynamic> sale) {
    final date = DateTime.parse(sale['created_at']);
    final amount = sale['final_amount'] as double? ?? 0;
    final customer = sale['customer_name'] ?? _getText('Guest', 'Panauhin');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green[100],
          child: Icon(Icons.receipt, color: Colors.green[700]),
        ),
        title: Text(
          '#${sale['invoice_number']}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${DateFormat('MMM dd, hh:mm a').format(date)} • $customer',
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Text(
          formatPeso(amount),
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
        ),
        onTap: () => _navigateToTab(4),
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}