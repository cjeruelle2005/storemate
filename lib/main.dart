import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'providers/theme_provider.dart';
import 'screens/home_screen.dart';
import 'screens/sale_screen.dart';
import 'screens/products_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/transaction_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/onboarding_screen.dart';

void main() async {
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final savedLanguage = prefs.getString('language') ?? 'en';
  final storeName = prefs.getString('store_name');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: StoreMate(
        savedLanguage: savedLanguage,
        showOnboarding: storeName == null || storeName.isEmpty,
      ),
    ),
  );
}

class StoreMate extends StatelessWidget {
  final String savedLanguage;
  final bool showOnboarding;
  const StoreMate({super.key, required this.savedLanguage, required this.showOnboarding});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MaterialApp(
      title: 'StoreMate',
      theme: ThemeData(
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green, brightness: Brightness.light),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.green, foregroundColor: Colors.white, elevation: 0, centerTitle: true),
        drawerTheme: const DrawerThemeData(backgroundColor: Colors.white, width: 280),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green, brightness: Brightness.dark),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(backgroundColor: Colors.green, foregroundColor: Colors.white, elevation: 0, centerTitle: true),
        drawerTheme: DrawerThemeData(backgroundColor: Colors.grey[900], width: 280),
      ),
      themeMode: themeProvider.themeMode,
      home: showOnboarding
          ? OnboardingScreen(savedLanguage: savedLanguage)
          : MainScreen(savedLanguage: savedLanguage),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MainScreen extends StatefulWidget {
  final String savedLanguage;
  const MainScreen({super.key, required this.savedLanguage});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  late String _currentLanguage;
  int _selectedIndex = 0;
  late List<Widget> _screens;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String _storeName = 'StoreMate';
  String? _storeLogoPath;
  String _storeAddress = '';
  String _storePhone = '';

  @override
  void initState() {
    super.initState();
    _currentLanguage = widget.savedLanguage;
    _loadStoreInfo();
    _initializeScreens();
  }

  Future<void> _loadStoreInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _storeName = prefs.getString('store_name') ?? 'StoreMate';
      _storeAddress = prefs.getString('store_address') ?? '';
      _storePhone = prefs.getString('store_phone') ?? '';
      final logoPath = prefs.getString('store_logo_path');
      if (logoPath != null && File(logoPath).existsSync()) {
        _storeLogoPath = logoPath;
      }
    });
  }

  void _initializeScreens() {
    _screens = [
      HomeScreen(language: _currentLanguage, onNavigate: _navigateToScreen),
      SaleScreen(language: _currentLanguage),
      ProductsScreen(language: _currentLanguage),
      CustomersScreen(language: _currentLanguage),
      TransactionScreen(language: _currentLanguage),
      ReportsScreen(language: _currentLanguage),
      ExpensesScreen(language: _currentLanguage),
      SettingsScreen(language: _currentLanguage, onLanguageChanged: _updateLanguage),
    ];
  }

  void _navigateToScreen(int index) {
    setState(() => _selectedIndex = index);
    Navigator.pop(context);
  }

  void _updateLanguage(String newLanguage) async {
    setState(() {
      _currentLanguage = newLanguage;
      _initializeScreens();
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', newLanguage);
  }

  String _getText(String en, String tl) => _currentLanguage == 'en' ? en : tl;

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(_storeName),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              DrawerHeader(
                decoration: BoxDecoration(
                  color: isDarkMode ? Colors.green.shade900 : Colors.green,
                ),
                child: Row(
                  children: [
                    if (_storeLogoPath != null && File(_storeLogoPath!).existsSync())
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.file(File(_storeLogoPath!), width: 60, height: 60, fit: BoxFit.cover),
                      )
                    else
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.store, size: 40, color: Colors.white),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            _storeName,
                            style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                          ),
                          if (_storeAddress.isNotEmpty)
                            Text(
                              _storeAddress,
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          if (_storePhone.isNotEmpty)
                            Text(
                              _storePhone,
                              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _buildDrawerItem(0, Icons.dashboard, _getText('Home', 'Bahay')),
                    _buildDrawerItem(1, Icons.shopping_cart, _getText('Sale', 'Benta')),
                    _buildDrawerItem(2, Icons.inventory, _getText('Products', 'Tinda')),
                    _buildDrawerItem(3, Icons.people, _getText('Customers', 'Customer')),
                    _buildDrawerItem(4, Icons.receipt, _getText('Transaction', 'Transaksyon')),
                    _buildDrawerItem(5, Icons.bar_chart, _getText('Reports', 'Ulat')),
                    _buildDrawerItem(6, Icons.money_off, _getText('Expenses', 'Gastos')),
                    _buildDrawerItem(7, Icons.settings, _getText('Settings', 'Ayos')),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  _getText('Offline Mode • All data stored locally', 'Offline Mode • Lahat ng data ay lokal'),
                  style: TextStyle(color: Colors.grey[600], fontSize: 11),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
      body: _screens[_selectedIndex],
    );
  }

  Widget _buildDrawerItem(int index, IconData icon, String title) {
    final isSelected = _selectedIndex == index;
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;
    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.green : (isDarkMode ? Colors.grey[400] : Colors.grey[700])),
      title: Text(title, style: TextStyle(color: isSelected ? Colors.green : (isDarkMode ? Colors.white : null), fontWeight: isSelected ? FontWeight.bold : null)),
      selected: isSelected,
      selectedTileColor: Colors.green.withOpacity(0.1),
      onTap: () => _navigateToScreen(index),
    );
  }
}