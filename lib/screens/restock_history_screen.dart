import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/database.dart';
import '../utils/helpers.dart';

class RestockHistoryScreen extends StatelessWidget {
  final int productId;
  final String productName;
  final String language;

  const RestockHistoryScreen({
    super.key,
    required this.productId,
    required this.productName,
    required this.language,
  });

  String _getText(String en, String tl) => language == 'en' ? en : tl;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxWidth: 400, maxHeight: 500),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _getText('Restock History', 'Kasaysayan ng Restock'),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              productName,
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const Divider(),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: DatabaseHelper.instance.getRestockHistory(productId),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(_getText('Error loading history', 'Error sa pag-load ng kasaysayan')),
                    );
                  }
                  final history = snapshot.data ?? [];
                  if (history.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text(_getText('No restock records found.', 'Walang nakitang restock record.')),
                        ],
                      ),
                    );
                  }
                  return ListView.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final record = history[index];
                      final date = DateTime.parse(record['date']);
                      final quantity = record['quantity'] as int;
                      final notes = record['notes'] as String?;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.green[100],
                          child: Text('${index + 1}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                        title: Text('${_getText('Quantity', 'Dami')}: $quantity'),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormat('MMM dd, yyyy hh:mm a').format(date)),
                            if (notes != null && notes.isNotEmpty)
                              Text('${_getText('Notes', 'Paalala')}: $notes', style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: Text(_getText('Close', 'Isara')),
            ),
          ],
        ),
      ),
    );
  }
}