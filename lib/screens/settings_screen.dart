import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/database.dart';

class SettingsScreen extends StatefulWidget {
  final String language;
  final Function(String) onLanguageChanged;

  const SettingsScreen({
    super.key,
    required this.language,
    required this.onLanguageChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  bool _isLoading = false;
  String? _backupInfo;
  String _storeName = 'TinderoOS';
  String _storePhone = '0912 345 6789';
  String _storeAddress = '';

  @override
  void initState() {
    super.initState();
    _loadStoreInfo();
    _loadBackupInfo();
  }

  Future<void> _loadStoreInfo() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _storeName = prefs.getString('store_name') ?? 'TinderoOS';
      _storePhone = prefs.getString('store_phone') ?? '0912 345 6789';
      _storeAddress = prefs.getString('store_address') ?? '';
    });
  }

  Future<void> _saveStoreInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_name', _storeName);
    await prefs.setString('store_phone', _storePhone);
    await prefs.setString('store_address', _storeAddress);
  }

  Future<void> _loadBackupInfo() async {
    try {
      final dbPath = await _db.getDatabasePath();
      final file = File(dbPath);
      if (await file.exists()) {
        final size = await file.length();
        final lastModified = await file.lastModified();
        setState(() {
          _backupInfo = '${_formatFileSize(size)} • ${DateFormat('MMM dd, yyyy').format(lastModified)}';
        });
      }
    } catch (e) {
      print('Error loading backup info: $e');
    }
  }

  String _getText(String en, String tl) {
    return widget.language == 'en' ? en : tl;
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _exportBackup() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final dbPath = await _db.getDatabasePath();
      final sourceFile = File(dbPath);
      
      if (!await sourceFile.exists()) {
        throw Exception('Database file not found');
      }
      
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/TinderoOS_Backups');
      
      if (!await backupDir.exists()) {
        await backupDir.create(recursive: true);
      }
      
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final backupFile = File('${backupDir.path}/tinderoos_backup_$timestamp.db');
      
      await sourceFile.copy(backupFile.path);
      
      setState(() {
        _backupInfo = 'Backup created: $timestamp';
      });
      
      _showMessage(_getText(
        'Backup saved to Documents/TinderoOS_Backups',
        'Na-save ang backup sa Documents/TinderoOS_Backups',
      ));
      
      await _loadBackupInfo();
    } catch (e) {
      print('Export error: $e');
      _showMessage(_getText('Error creating backup', 'Error sa paggawa ng backup'));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _showRestoreDialog() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/TinderoOS_Backups');
      
      if (!await backupDir.exists()) {
        _showMessage(_getText('No backups found', 'Walang nakitang backup'));
        return;
      }
      
      final backupFiles = await backupDir.list().where((entity) => 
        entity is File && entity.path.endsWith('.db') && entity.path.contains('backup')
      ).toList();
      
      if (backupFiles.isEmpty) {
        _showMessage(_getText('No backup files found', 'Walang nakitang backup file'));
        return;
      }
      
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_getText('Restore Backup', 'I-restore ang Backup')),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_getText(
                  'Select a backup to restore. This will replace ALL current data.',
                  'Pumili ng backup na ire-restore. Papalitan nito ang LAHAT ng kasalukuyang data.',
                )),
                const SizedBox(height: 16),
                ...backupFiles.map((entity) {
                  final file = entity as File;
                  final fileName = file.path.split('/').last;
                  return ListTile(
                    leading: const Icon(Icons.restore),
                    title: Text(fileName),
                    subtitle: Text(DateFormat('MMM dd, yyyy HH:mm').format(file.lastModifiedSync())),
                    onTap: () {
                      Navigator.pop(context);
                      _confirmRestore(file.path);
                    },
                  );
                }),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_getText('Cancel', 'Kanselahin')),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Restore dialog error: $e');
      _showMessage(_getText('Error loading backups', 'Error sa pag-load ng backup'));
    }
  }

  Future<void> _confirmRestore(String backupPath) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Confirm Restore', 'Kumpirmahin ang Restore')),
        content: Text(_getText(
          'WARNING: This will delete ALL current data and replace it with the backup. This cannot be undone. Are you sure?',
          'BABALA: Buburahin nito ang LAHAT ng kasalukuyang data at papalitan ng backup. Hindi ito maaaring ibalik. Sigurado ka ba?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Navigator.pop(context);
              await _performRestore(backupPath);
            },
            child: Text(_getText('Restore', 'I-restore')),
          ),
        ],
      ),
    );
  }

  Future<void> _performRestore(String backupPath) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final currentDbPath = await _db.getDatabasePath();
      final backupFile = File(backupPath);
      
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found');
      }
      
      await backupFile.copy(currentDbPath);
      
      _showMessage(_getText('Restore completed! Restart the app.', 'Restore completed! I-restart ang app.'));
      
      await _loadBackupInfo();
    } catch (e) {
      print('Restore error: $e');
      _showMessage(_getText('Error restoring backup', 'Error sa pag-restore ng backup'));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _confirmClearAllData() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Clear All Data', 'Burahin Lahat ng Data')),
        content: Text(_getText(
          'WARNING: This will permanently delete ALL customers, products, sales, suppliers, and expenses. This cannot be undone. Are you absolutely sure?',
          'BABALA: Buburahin nito ang LAHAT ng customer, produkto, benta, supplier, at gastos. Hindi ito maaaring ibalik. Sigurado ka ba talaga?',
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_getText('Cancel', 'Kanselahin')),
          ),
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
    setState(() {
      _isLoading = true;
    });

    try {
      await _db.clearAllData();
      _showMessage(_getText('All data cleared successfully!', 'Matagumpay na nabura ang lahat ng data!'));
      await _loadBackupInfo();
    } catch (e) {
      _showMessage(_getText('Error clearing data', 'Error sa pagbura ng data'));
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showStoreInfoDialog() {
    final nameController = TextEditingController(text: _storeName);
    final phoneController = TextEditingController(text: _storePhone);
    final addressController = TextEditingController(text: _storeAddress);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_getText('Store Information', 'Impormasyon ng Tindahan')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  labelText: _getText('Store Name', 'Pangalan ng Tindahan'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phoneController,
                decoration: InputDecoration(
                  labelText: _getText('Phone Number', 'Numero ng Telepono'),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressController,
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
              setState(() {
                _storeName = nameController.text.trim().isEmpty ? 'TinderoOS' : nameController.text.trim();
                _storePhone = phoneController.text.trim().isEmpty ? '0912 345 6789' : phoneController.text.trim();
                _storeAddress = addressController.text.trim();
              });
              await _saveStoreInfo();
              Navigator.pop(context);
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
      builder: (context) => AlertDialog(
        title: Text(_getText('About TinderoOS', 'Tungkol sa TinderoOS')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.storefront, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'TinderoOS',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              _getText('Version 1.0.0', 'Bersyon 1.0.0'),
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Text(
              _getText(
                'A complete store management system for sari-sari stores.',
                'Isang kumpletong sistema para sa sari-sari store.',
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              _getText('Features:', 'Mga Feature:'),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              '• POS System\n• Product Management\n• Customer Utang Tracking\n• Sales History\n• Profit Reports\n• Expense Tracking\n• Supplier Management\n• Backup & Restore',
              style: TextStyle(fontSize: 12, color: Colors.grey[700]),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text(
              _getText('Made with ❤️ for Filipino store owners', 'Gawa nang may ❤️ para sa mga Pilipinong tindero'),
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            title: Text(_getText('Settings', 'Ayos')),
            floating: true,
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          SliverPadding(
            padding: const EdgeInsets.all(16),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildSectionHeader(
                  _getText('Store Information', 'Impormasyon ng Tindahan'),
                  Icons.store,
                ),
                const SizedBox(height: 8),
                _buildStoreInfoCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(
                  _getText('Appearance', 'Hitsura'),
                  Icons.palette,
                ),
                const SizedBox(height: 8),
                _buildLanguageCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(
                  _getText('Data Management', 'Pamahalaan ang Data'),
                  Icons.storage,
                ),
                const SizedBox(height: 8),
                _buildDataManagementCard(),
                const SizedBox(height: 24),
                _buildSectionHeader(
                  _getText('About', 'Tungkol sa'),
                  Icons.info,
                ),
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
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildStoreInfoCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: _showStoreInfoDialog,
        borderRadius: BorderRadius.circular(12),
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
                subtitle: Text(_storeAddress.isEmpty ? _getText('Not set', 'Wala pa') : _storeAddress),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _getText('Language', 'Wika'),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _buildLanguageOption(
                    'English',
                    'en',
                    Icons.language,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildLanguageOption(
                    'Tagalog',
                    'tl',
                    Icons.translate,
                  ),
                ),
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
          _showMessage(
            _getText(
              'Language changed to $label',
              'Wika ay pinalitan sa $label',
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey[300]!,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? Colors.white : Colors.grey[600],
              size: 28,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.grey[700],
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (isSelected)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Icon(Icons.check_circle, size: 14, color: Colors.white),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataManagementCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildDataOption(
              icon: Icons.backup,
              title: _getText('Export Backup', 'I-export ang Backup'),
              subtitle: _getText(
                'Save all data to a backup file',
                'I-save lahat ng data sa backup file',
              ),
              onTap: _exportBackup,
              color: Colors.blue,
            ),
            const Divider(),
            _buildDataOption(
              icon: Icons.restore,
              title: _getText('Restore Backup', 'I-restore ang Backup'),
              subtitle: _getText(
                'Restore data from a backup file',
                'I-restore ang data mula sa backup file',
              ),
              onTap: _showRestoreDialog,
              color: Colors.orange,
            ),
            const Divider(),
            _buildDataOption(
              icon: Icons.delete_forever,
              title: _getText('Clear All Data', 'Burahin Lahat ng Data'),
              subtitle: _getText(
                'Delete all customers, products, sales, and expenses',
                'Burahin lahat ng customer, produkto, benta, at gastos',
              ),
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
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: _showAboutDialog,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.storefront, size: 48, color: Colors.green),
              const SizedBox(height: 8),
              const Text(
                'TinderoOS',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                _getText('Version 1.0.0', 'Bersyon 1.0.0'),
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              const SizedBox(height: 8),
              Text(
                _getText(
                  'Tap to learn more',
                  'I-tap para matuto pa',
                ),
                style: TextStyle(fontSize: 12, color: Colors.green),
              ),
            ],
          ),
        ),
      ),
    );
  }
}