import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class BackupRestoreScreen extends StatefulWidget {
  final String language;
  const BackupRestoreScreen({super.key, required this.language});

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<FileSystemEntity> _backupFiles = [];
  bool _isLoading = true;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _loadBackups();
  }

  Future<void> _loadBackups() async {
    setState(() => _isLoading = true);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final backupDir = Directory('${directory.path}/TinderoOS_Backups');
      if (await backupDir.exists()) {
        final files = await backupDir.list().where((entity) =>
            entity is File && entity.path.endsWith('.db') && entity.path.contains('backup')).toList();
        // Sort by last modified descending
        files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
        setState(() {
          _backupFiles = files;
          _isLoading = false;
        });
      } else {
        setState(() {
          _backupFiles = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showMessage(_getText('Error loading backups', 'Error sa pag-load ng backup'));
    }
  }

  String _getText(String en, String tl) => widget.language == 'en' ? en : tl;
  
  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _restoreBackup(String filePath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Restore Backup', 'I-restore ang Backup')),
        content: Text(_getText(
          'Restoring will replace ALL current data with the backup. This cannot be undone. Continue?',
          'Ang pag-restore ay papalitan ang LAHAT ng kasalukuyang data ng backup. Hindi ito maaaring ibalik. Magpatuloy?',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_getText('Restore', 'I-restore')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isRestoring = true);

    try {
      final currentDbPath = await _db.getDatabasePath();
      final backupFile = File(filePath);
      
      if (!await backupFile.exists()) {
        throw Exception('Backup file not found');
      }
      
      // Close any open database connections (the app will recreate on next access)
      // Copy backup to current database location
      await backupFile.copy(currentDbPath);
      
      _showMessage(_getText('Restore completed! Restart the app.', 'Restore completed! I-restart ang app.'));
      
      // Optionally restart the app automatically
      // For now, we just reload the backup list and show a message
      await _loadBackups();
    } catch (e) {
      _showMessage(_getText('Error restoring backup', 'Error sa pag-restore ng backup'));
    } finally {
      setState(() => _isRestoring = false);
    }
  }

  Future<void> _deleteBackup(String filePath) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_getText('Delete Backup', 'Burahin ang Backup')),
        content: Text(_getText(
          'Are you sure you want to delete this backup file?',
          'Sigurado ka bang gusto mong burahin ang backup file na ito?',
        )),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_getText('Cancel', 'Kanselahin'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_getText('Delete', 'Burahin')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        _showMessage(_getText('Backup deleted', 'Nabura ang backup'));
        await _loadBackups();
      }
    } catch (e) {
      _showMessage(_getText('Error deleting backup', 'Error sa pagbura ng backup'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getText('Backup & Restore', 'Backup at Restore')),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadBackups,
            tooltip: _getText('Refresh', 'I-refresh'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _backupFiles.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.backup, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        _getText('No backups found.', 'Walang nakitang backup.'),
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getText('Create a backup from Settings > Export Backup', 'Gumawa ng backup mula sa Settings > Export Backup'),
                        style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _backupFiles.length,
                  itemBuilder: (context, index) {
                    final file = _backupFiles[index] as File;
                    final fileName = file.path.split('/').last;
                    final stat = file.statSync();
                    final size = stat.size;
                    final modified = stat.modified;
                    final isLatest = index == 0;
                    
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        children: [
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isLatest ? Colors.green[100] : Colors.grey[200],
                              child: Icon(
                                Icons.backup,
                                color: isLatest ? Colors.green : Colors.grey[600],
                              ),
                            ),
                            title: Text(
                              fileName,
                              style: TextStyle(
                                fontWeight: isLatest ? FontWeight.bold : FontWeight.normal,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${_formatFileSize(size)} • ${DateFormat('MMM dd, yyyy HH:mm').format(modified)}',
                                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                                ),
                                if (isLatest)
                                  Container(
                                    margin: const EdgeInsets.only(top: 4),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green[100],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      _getText('Latest', 'Pinakabago'),
                                      style: TextStyle(fontSize: 10, color: Colors.green[800]),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.restore, color: Colors.blue),
                                  onPressed: _isRestoring ? null : () => _restoreBackup(file.path),
                                  tooltip: _getText('Restore', 'I-restore'),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: _isRestoring ? null : () => _deleteBackup(file.path),
                                  tooltip: _getText('Delete', 'Burahin'),
                                ),
                              ],
                            ),
                          ),
                          if (_isRestoring)
                            const Padding(
                              padding: EdgeInsets.all(8),
                              child: LinearProgressIndicator(),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}