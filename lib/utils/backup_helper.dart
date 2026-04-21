// lib/utils/backup_helper.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';

class BackupHelper {
  static final BackupHelper _instance = BackupHelper._internal();
  factory BackupHelper() => _instance;
  BackupHelper._internal();

  final DatabaseHelper _db = DatabaseHelper.instance;
  
  /// Directory where backups are stored
  Future<Directory> getBackupDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    final backupDir = Directory('${appDir.path}/TinderoOS_Backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    return backupDir;
  }

  /// Create a manual backup. Returns the backup file path or null on failure.
  Future<String?> createBackup({String? customName}) async {
    try {
      final dbPath = await _db.getDatabasePath();
      final sourceFile = File(dbPath);
      if (!await sourceFile.exists()) {
        debugPrint('BackupHelper: Database file not found');
        return null;
      }

      final backupDir = await getBackupDir();
      final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final fileName = customName ?? 'tinderoos_backup_$timestamp.db';
      final backupFile = File('${backupDir.path}/$fileName');
      
      await sourceFile.copy(backupFile.path);
      
      // Verify copy was successful (compare file size)
      if (await backupFile.exists() && await backupFile.length() == await sourceFile.length()) {
        // Update last backup timestamp in SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('last_backup_time', DateTime.now().toIso8601String());
        await prefs.setString('last_backup_file', backupFile.path);
        
        // Prune old backups (keep only last 5)
        await _pruneOldBackups(keepCount: 5);
        
        debugPrint('BackupHelper: Backup created at ${backupFile.path}');
        return backupFile.path;
      } else {
        debugPrint('BackupHelper: Backup verification failed');
        return null;
      }
    } catch (e) {
      debugPrint('BackupHelper: Error creating backup - $e');
      return null;
    }
  }

  /// Prune backups keeping only the most recent [keepCount] files.
  Future<void> _pruneOldBackups({int keepCount = 5}) async {
    try {
      final backupDir = await getBackupDir();
      final files = await backupDir.list()
          .where((entity) => entity is File && entity.path.endsWith('.db') && entity.path.contains('backup'))
          .toList();
      
      if (files.length <= keepCount) return;
      
      // Sort by last modified descending
      files.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
      
      // Delete older files
      for (int i = keepCount; i < files.length; i++) {
        await files[i].delete();
        debugPrint('BackupHelper: Pruned old backup ${files[i].path.split('/').last}');
      }
    } catch (e) {
      debugPrint('BackupHelper: Error pruning backups - $e');
    }
  }

  /// Get list of available backups with metadata.
  Future<List<BackupInfo>> getBackups() async {
    final List<BackupInfo> backups = [];
    try {
      final backupDir = await getBackupDir();
      final files = await backupDir.list()
          .where((entity) => entity is File && entity.path.endsWith('.db') && entity.path.contains('backup'))
          .toList();
      
      for (var entity in files) {
        final file = entity as File;
        final stat = await file.stat();
        final size = stat.size;
        final modified = stat.modified;
        final fileName = file.path.split('/').last;
        
        // Extract timestamp from filename (format: tinderoos_backup_yyyyMMdd_HHmmss.db)
        DateTime? backupDate;
        try {
          final timestampPart = fileName.replaceAll('tinderoos_backup_', '').replaceAll('.db', '');
          backupDate = DateFormat('yyyyMMdd_HHmmss').parse(timestampPart);
        } catch (e) {
          backupDate = modified;
        }
        
        backups.add(BackupInfo(
          path: file.path,
          fileName: fileName,
          size: size,
          created: backupDate ?? modified,
          modified: modified,
        ));
      }
      
      // Sort by date descending
      backups.sort((a, b) => b.created.compareTo(a.created));
    } catch (e) {
      debugPrint('BackupHelper: Error listing backups - $e');
    }
    return backups;
  }

  /// Restore a backup from file path.
  /// Returns true on success, false on failure.
  Future<bool> restoreBackup(String backupPath, {VoidCallback? onSuccess}) async {
    try {
      final backupFile = File(backupPath);
      if (!await backupFile.exists()) {
        debugPrint('BackupHelper: Backup file not found');
        return false;
      }
      
      // Simple integrity check: file size > 0
      if (await backupFile.length() == 0) {
        debugPrint('BackupHelper: Backup file is empty');
        return false;
      }
      
      final currentDbPath = await _db.getDatabasePath();
      
      // Copy backup to current database location
      await backupFile.copy(currentDbPath);
      
      debugPrint('BackupHelper: Restored backup from $backupPath');
      if (onSuccess != null) onSuccess();
      return true;
    } catch (e) {
      debugPrint('BackupHelper: Error restoring backup - $e');
      return false;
    }
  }

  /// Delete a backup file.
  Future<bool> deleteBackup(String backupPath) async {
    try {
      final file = File(backupPath);
      if (await file.exists()) {
        await file.delete();
        debugPrint('BackupHelper: Deleted backup $backupPath');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('BackupHelper: Error deleting backup - $e');
      return false;
    }
  }

  /// Schedule automatic backups (weekly). Call this once at app startup.
  Future<void> scheduleAutoBackup() async {
    await checkAndCreateAutoBackup();
  }

  /// Check if it's time for an automatic backup (weekly) and create one if needed.
  Future<void> checkAndCreateAutoBackup() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastBackupStr = prefs.getString('last_backup_time');
      
      if (lastBackupStr == null) {
        // No backup ever, create one now
        await createBackup(customName: 'tinderoos_auto_backup_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.db');
        return;
      }
      
      final lastBackup = DateTime.parse(lastBackupStr);
      final now = DateTime.now();
      final daysSinceLastBackup = now.difference(lastBackup).inDays;
      
      if (daysSinceLastBackup >= 7) {
        await createBackup(customName: 'tinderoos_auto_backup_${DateFormat('yyyyMMdd_HHmmss').format(now)}.db');
        debugPrint('BackupHelper: Created weekly auto-backup');
      }
    } catch (e) {
      debugPrint('BackupHelper: Error checking auto-backup - $e');
    }
  }

  /// Get the last backup info.
  Future<BackupInfo?> getLastBackup() async {
    final backups = await getBackups();
    if (backups.isEmpty) return null;
    return backups.first;
  }

  /// Format file size for display.
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}

/// Class holding backup metadata.
class BackupInfo {
  final String path;
  final String fileName;
  final int size;
  final DateTime created;
  final DateTime modified;
  
  BackupInfo({
    required this.path,
    required this.fileName,
    required this.size,
    required this.created,
    required this.modified,
  });
}