import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import '../models/database.dart';
import '../providers/theme_provider.dart';

class SettingsScreen extends StatefulWidget {
  final String language;
  final Function(String) onLanguageChanged;
  const SettingsScreen({super.key, required this.language, required this.onLanguageChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _isLoading = false;
  String _storeName = 'Not set';
  String _storePhone = 'Not set';
  String _storeAddress = 'Not set';
  String? _storeLogoPath;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadStoreInfo();
    _loadStoreLogo();
  }

  Future<void> _loadStoreInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _storeName = prefs.getString('store_name') ?? 'Not set';
      _storePhone = prefs.getString('store_phone') ?? 'Not set';
      _storeAddress = prefs.getString('store_address') ?? 'Not set';
    });
  }

  Future<void> _loadStoreLogo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _storeLogoPath = prefs.getString('store_logo_path');
    });
  }

  Future<void> _saveStoreInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_name', _storeName == 'Not set' ? '' : _storeName);
    await prefs.setString('store_phone', _storePhone == 'Not set' ? '' : _storePhone);
    await prefs.setString('store_address', _storeAddress == 'Not set' ? '' : _storeAddress);
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      // Save the image to app's local storage to persist across app restarts
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'store_logo.png';
      final savedPath = '${appDir.path}/$fileName';
      final File savedImage = await File(pickedFile.path).copy(savedPath);
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('store_logo_path', savedPath);
      
      setState(() {
        _storeLogoPath = savedPath;
      });
      _showMessage(_getText('Logo updated!', 'Na-update ang logo!'));
    }
  }

  Future<void> _removeLogo() async {
    if (_storeLogoPath != null) {
      final file = File(_storeLogoPath!);
      if (await file.exists()) {
        await file.delete();
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('store_logo_path');
      setState(() {
        _storeLogoPath = null;
      });
      _showMessage(_getText('Logo removed', 'Tinanggal ang logo'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  
  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _exportBackup() async {
    setState(() => _isLoading = true);
    try {
      final dbPath = await _db.getDatabasePath();
      final sourceFile = File(dbPath);
      if (!await sourceFile.exists()) throw Exception('Database file not found');
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/StoreMate_Backups');
      if (!await backupDir.exists()) await backupDir.create(recursive: true);
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final backupFile = File('${backupDir.path}/storemate_backup_$timestamp.db');
      await sourceFile.copy(backupFile.path);
      _showMessage(_getText('Backup saved to Documents/StoreMate_Backups', 'Na-save ang backup sa Documents/StoreMate_Backups'));
    } catch (e) {
      _showMessage(_getText('Error creating backup', 'Error sa paggawa ng backup'));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmClearAllData() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Clear All Data', 'Burahin Lahat ng Data')),
        content: Text(_getText(
          'WARNING: This will permanently delete ALL customers, products, sales, and expenses. This cannot be undone. Are you absolutely sure?',
          'BABALA: Buburahin nito ang LAHAT ng customer, produkto, benta, at gastos. Hindi ito maaaring ibalik. Sigurado ka ba talaga?',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await _clearAllData();
            },
            child: Text(_getText('Yes, Delete Everything', 'Oo, Burahin Lahat')),
          ),
        ],
      ),
    );
  }

  Future<void> _clearAllData() async {
    setState(() => _isLoading = true);
    try {
      await _db.clearAllData();
      _showMessage(_getText('All data cleared successfully!', 'Matagumpay na nabura ang lahat ng data!'));
    } catch (e) {
      _showMessage(_getText('Error clearing data', 'Error sa pagbura ng data'));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showStoreInfoDialog() {
    final nameCtrl = TextEditingController(text: _storeName == 'Not set' ? '' : _storeName);
    final phoneCtrl = TextEditingController(text: _storePhone == 'Not set' ? '' : _storePhone);
    final addressCtrl = TextEditingController(text: _storeAddress == 'Not set' ? '' : _storeAddress);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Store Information', 'Impormasyon ng Tindahan')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: _getText('Store Name', 'Pangalan ng Tindahan'))),
              const SizedBox(height: 12),
              TextField(controller: phoneCtrl, decoration: InputDecoration(labelText: _getText('Phone Number', 'Numero ng Telepono')), keyboardType: TextInputType.phone),
              const SizedBox(height: 12),
              TextField(controller: addressCtrl, decoration: InputDecoration(labelText: _getText('Address', 'Address')), maxLines: 2),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            onPressed: () async {
              setState(() {
                _storeName = nameCtrl.text.trim().isEmpty ? 'Not set' : nameCtrl.text.trim();
                _storePhone = phoneCtrl.text.trim().isEmpty ? 'Not set' : phoneCtrl.text.trim();
                _storeAddress = addressCtrl.text.trim().isEmpty ? 'Not set' : addressCtrl.text.trim();
              });
              await _saveStoreInfo();
              Navigator.pop(ctx);
              _showMessage(_getText('Store info saved!', 'Na-save ang impormasyon ng tindahan!'));
            },
            child: Text(_getText('Save', 'I-save')),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('About StoreMate', 'Tungkol sa StoreMate')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            const Text('StoreMate', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(_getText('Version 1.0.0', 'Bersyon 1.0.0'), style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 16),
            Text(_getText('A complete store management system for sari-sari stores.', 'Isang kumpletong sistema para sa sari-sari store.'), textAlign: TextAlign.center),
            const Divider(),
            const Text('Features:', style: TextStyle(fontWeight: FontWeight.bold)),
            const Text('• POS System\n• Product Management\n• Customer Utang Tracking\n• Sales History\n• Profit Reports\n• Expense Tracking\n• Backup & Restore', style: TextStyle(fontSize: 12)),
            const Divider(),
            Text(
              _getText('Developed by Team StoreMate', 'Binuo ng Team StoreMate'),
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_getText('Close', 'Isara')))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final isDarkMode = themeProvider.isDarkMode;

    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Settings', 'Ayos')),
        centerTitle: true,
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Store Logo Section
                _buildSectionHeader(_getText('Store Logo', 'Logo ng Tindahan'), Icons.image),
                const SizedBox(height: 8),
                _buildStoreLogoCard(),
                const SizedBox(height: 24),
                // Store Information Section
                _buildSectionHeader(_getText('Store Information', 'Impormasyon ng Tindahan'), Icons.store),
                const SizedBox(height: 8),
                _buildStoreInfoCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(_getText('Appearance', 'Hitsura'), Icons.palette),
                const SizedBox(height: 8),
                _buildDarkModeCard(themeProvider, isDarkMode),
                const SizedBox(height: 8),
                _buildLanguageCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(_getText('Data Management', 'Pamahalaan ang Data'), Icons.storage),
                const SizedBox(height: 8),
                _buildDataManagementCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(_getText('About', 'Tungkol sa'), Icons.info),
                const SizedBox(height: 8),
                _buildAboutCard(),
                const SizedBox(height: 80),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.green, size: 20),
        const SizedBox(width: 8),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildStoreLogoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (_storeLogoPath != null && File(_storeLogoPath!).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(_storeLogoPath!),
                  height: 100,
                  width: 100,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                height: 100,
                width: 100,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.store, size: 50, color: Colors.grey),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.photo_library, size: 18),
                  label: Text(_getText('Choose Logo', 'Pumili ng Logo')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                if (_storeLogoPath != null)
                  OutlinedButton.icon(
                    onPressed: _removeLogo,
                    icon: const Icon(Icons.delete, size: 18, color: Colors.red),
                    label: Text(_getText('Remove', 'Tanggalin')),
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDarkModeCard(ThemeProvider themeProvider, bool isDarkMode) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  isDarkMode ? Icons.dark_mode : Icons.light_mode,
                  color: Colors.green,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getText('Dark Mode', 'Dark Mode'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                    ),
                    Text(
                      isDarkMode ? _getText('On', 'Naka-on') : _getText('Off', 'Naka-off'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
            Switch(
              value: isDarkMode,
              onChanged: (_) => themeProvider.toggleTheme(),
              activeColor: Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: _showStoreInfoDialog,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.store, color: Colors.green),
                title: Text(_getText('Store Name', 'Pangalan ng Tindahan')),
                subtitle: Text(_storeName),
                trailing: const Icon(Icons.edit, size: 20),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.phone, color: Colors.green),
                title: Text(_getText('Phone', 'Telepono')),
                subtitle: Text(_storePhone),
                trailing: const Icon(Icons.edit, size: 20),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.location_on, color: Colors.green),
                title: Text(_getText('Address', 'Address')),
                subtitle: Text(_storeAddress),
                trailing: const Icon(Icons.edit, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_getText('Language', 'Wika'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _buildLanguageOption('English', 'en', Icons.language)),
                const SizedBox(width: 12),
                Expanded(child: _buildLanguageOption('Tagalog', 'tl', Icons.translate)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageOption(String label, String code, IconData icon) {
    final isSelected = widget.language == code;
    return InkWell(
      onTap: () {
        if (widget.language != code) {
          widget.onLanguageChanged(code);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isSelected ? Colors.green : Colors.grey[300]!),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? Colors.white : Colors.grey[600], size: 28),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey[700], fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
            if (isSelected) const Padding(padding: EdgeInsets.only(top: 4), child: Icon(Icons.check_circle, size: 14, color: Colors.white)),
          ],
        ),
      ),
    );
  }

  Widget _buildDataManagementCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildDataOption(
              icon: Icons.backup,
              title: _getText('Export Backup', 'I-export ang Backup'),
              subtitle: _getText('Save all data to a backup file', 'I-save lahat ng data sa backup file'),
              onTap: _exportBackup,
              color: Colors.blue,
            ),
            const Divider(),
            _buildDataOption(
              icon: Icons.delete_forever,
              title: _getText('Clear All Data', 'Burahin Lahat ng Data'),
              subtitle: _getText('Delete all customers, products, sales, and expenses', 'Burahin lahat ng customer, produkto, benta, at gastos'),
              onTap: _confirmClearAllData,
              color: Colors.red,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required Color color,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, color: color),
      ),
      title: Text(title),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
      onTap: onTap,
    );
  }

  Widget _buildAboutCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: _showAboutDialog,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.storefront, size: 48, color: Colors.green),
              const SizedBox(height: 8),
              const Text('StoreMate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              Text(_getText('Version 1.0.0', 'Bersyon 1.0.0'), style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              const SizedBox(height: 8),
              Text(_getText('Tap to learn more', 'I-tap para matuto pa'), style: TextStyle(fontSize: 12, color: Colors.green)),
            ],
          ),
        ),
      ),
    );
  }
}