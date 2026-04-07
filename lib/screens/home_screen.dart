import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class HomeScreen extends StatefulWidget {
  final String language;
  final Function(int)? onNavigate;

  const HomeScreen({super.key, required this.language, this.onNavigate});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  
  // Dashboard data
  double _totalUtang = 0;
  double _todaySales = 0;
  int _lowStockCount = 0;
  int _totalProducts = 0;
  int _totalCustomers = 0;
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
      final lowStock = await _db.getLowStockItems();
      final allProducts = await _db.getAllItems();
      final allCustomers = await _db.getAllCustomers();

      setState(() {
        _totalUtang = totalUtang;
        _todaySales = todaySales;
        _lowStockCount = lowStock.length;
        _totalProducts = allProducts.length;
        _totalCustomers = allCustomers.length;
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

  String _formatPeso(double amount) {
    return NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);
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
            // App Bar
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

            // Main Content
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Error Message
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

                  // Loading Indicator
                  if (_isLoading)
                    const Center(child: CircularProgressIndicator()),

                  if (!_isLoading) ...[
                    // Welcome Card
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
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
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Stats Row 1
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Total Utang', 'Kabuuang Utang'),
                            value: _formatPeso(_totalUtang),
                            icon: Icons.people,
                            color: Colors.red,
                            onTap: () => _navigateToTab(3),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: _getText("Today's Sales", 'Benta Ngayon'),
                            value: _formatPeso(_todaySales),
                            icon: Icons.receipt,
                            color: Colors.green,
                            onTap: () => _navigateToTab(4),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Stats Row 2
                    Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Low Stock', 'Konti na lang'),
                            value: _lowStockCount.toString(),
                            icon: Icons.warning,
                            color: Colors.orange,
                            onTap: () => _navigateToTab(2),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildStatCard(
                            title: _getText('Products', 'Produkto'),
                            value: _totalProducts.toString(),
                            icon: Icons.inventory,
                            color: Colors.blue,
                            onTap: () => _navigateToTab(2),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Customers Card
                    InkWell(
                      onTap: () => _navigateToTab(3),
                      child: Card(
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.purple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.people_outline,
                                  color: Colors.purple,
                                  size: 28,
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _getText('Total Customers', 'Kabuuang Customer'),
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                    Text(
                                      _totalCustomers.toString(),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(Icons.chevron_right, color: Colors.grey[400]),
                            ],
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Quick Actions Title
                    Text(
                      _getText('Quick Actions', 'Mabilis na Aksyon'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Quick Actions Grid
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