import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'screens/home_screen.dart';
import 'screens/pos_screen.dart';
import 'screens/products_screen.dart';
import 'screens/customers_screen.dart';
import 'screens/sales_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/suppliers_screen.dart';
import 'screens/expenses_screen.dart';
import 'screens/settings_screen.dart';

void main() async {
  // Initialize FFI for Windows desktop support
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load saved language preference
  final prefs = await SharedPreferences.getInstance();
  final savedLanguage = prefs.getString('language') ?? 'en';
  
  runApp(TinderoOS(savedLanguage: savedLanguage));
}

class TinderoOS extends StatelessWidget {
  final String savedLanguage;
  
  const TinderoOS({super.key, required this.savedLanguage});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TinderoOS',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.green,
          primary: Colors.green,
          secondary: Colors.amber,
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.green,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.grey[50],
        ),
      ),
      home: MainScreen(savedLanguage: savedLanguage),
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
  late int _selectedIndex;
  late String _currentLanguage;
  late List<Widget> _screens;
  
  @override
  void initState() {
    super.initState();
    _selectedIndex = 0;
    _currentLanguage = widget.savedLanguage;
    _initializeScreens();
  }
  
  void _initializeScreens() {
    _screens = [
      HomeScreen(
        language: _currentLanguage,
        onNavigate: _onNavigateToTab,
      ),
      PosScreen(language: _currentLanguage),
      ProductsScreen(language: _currentLanguage),
      CustomersScreen(language: _currentLanguage),
      SalesScreen(language: _currentLanguage),
      ReportsScreen(language: _currentLanguage),
      SuppliersScreen(language: _currentLanguage),
      ExpensesScreen(language: _currentLanguage),
      SettingsScreen(
        language: _currentLanguage,
        onLanguageChanged: _updateLanguage,
      ),
    ];
  }
  
  void _onNavigateToTab(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  
  void _updateLanguage(String newLanguage) async {
    setState(() {
      _currentLanguage = newLanguage;
      _initializeScreens();
    });
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', newLanguage);
  }
  
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }
  
  String _getLabel(String en, String tl) {
    return _currentLanguage == 'en' ? en : tl;
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: 'POS',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.inventory),
            label: 'Products',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Customers',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.receipt),
            label: 'Sales',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Reports',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.business),
            label: 'Suppliers',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.money_off),
            label: 'Expenses',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}