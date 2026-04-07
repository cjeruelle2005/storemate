import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ========== FORMATTING HELPERS ==========

/// Format a number as Philippine Peso
/// Example: 1234.5 -> "₱1,234.50"
String formatPeso(double amount) {
  final NumberFormat formatter = NumberFormat.currency(
    locale: 'fil_PH',
    symbol: '₱',
    decimalDigits: 2,
  );
  return formatter.format(amount);
}

/// Format a number as Philippine Peso with no decimal places
/// Example: 1234.5 -> "₱1,235"
String formatPesoNoDecimal(double amount) {
  final NumberFormat formatter = NumberFormat.currency(
    locale: 'fil_PH',
    symbol: '₱',
    decimalDigits: 0,
  );
  return formatter.format(amount);
}

/// Format a number with commas
/// Example: 1234567 -> "1,234,567"
String formatNumber(int number) {
  return NumberFormat('#,###').format(number);
}

/// Format a double with 2 decimal places
/// Example: 123.4567 -> "123.46"
String formatDouble(double value) {
  return value.toStringAsFixed(2);
}

/// Format a date to readable string
/// Example: DateTime(2024, 1, 15) -> "Jan 15, 2024"
String formatDate(DateTime date) {
  return DateFormat('MMM dd, yyyy').format(date);
}

/// Format a date to short string
/// Example: DateTime(2024, 1, 15) -> "01/15/2024"
String formatDateShort(DateTime date) {
  return DateFormat('MM/dd/yyyy').format(date);
}

/// Format a date to full string with day
/// Example: DateTime(2024, 1, 15) -> "Monday, Jan 15, 2024"
String formatDateFull(DateTime date) {
  return DateFormat('EEEE, MMM dd, yyyy').format(date);
}

/// Format a date string to readable format
/// Example: "2024-01-15T10:30:00" -> "Jan 15, 2024"
String formatDateFromString(String dateString) {
  try {
    final date = DateTime.parse(dateString);
    return formatDate(date);
  } catch (e) {
    return dateString;
  }
}

/// Format time to readable string
/// Example: DateTime.now() -> "2:30 PM"
String formatTime(DateTime time) {
  return DateFormat('h:mm a').format(time);
}

/// Get current date as string (YYYY-MM-DD)
String getCurrentDateString() {
  return DateTime.now().toIso8601String().substring(0, 10);
}

/// Get current date time as string for database
String getCurrentDateTimeString() {
  return DateTime.now().toIso8601String();
}

// ========== VALIDATION HELPERS ==========

/// Check if a string is empty or null
bool isNullOrEmpty(String? str) {
  return str == null || str.trim().isEmpty;
}

/// Check if a string is a valid number
bool isValidNumber(String str) {
  if (isNullOrEmpty(str)) return false;
  return double.tryParse(str) != null;
}

/// Check if a string is a valid positive number
bool isValidPositiveNumber(String str) {
  if (!isValidNumber(str)) return false;
  final number = double.parse(str);
  return number > 0;
}

/// Check if a string is a valid integer
bool isValidInteger(String str) {
  if (isNullOrEmpty(str)) return false;
  return int.tryParse(str) != null;
}

/// Check if a string is a valid positive integer
bool isValidPositiveInteger(String str) {
  if (!isValidInteger(str)) return false;
  final number = int.parse(str);
  return number > 0;
}

/// Check if a string is a valid phone number (Philippines)
bool isValidPhoneNumber(String phone) {
  if (isNullOrEmpty(phone)) return false;
  final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  if (cleaned.startsWith('+63')) {
    return cleaned.length == 13;
  } else if (cleaned.startsWith('0')) {
    return cleaned.length == 11;
  } else if (cleaned.startsWith('9')) {
    return cleaned.length == 10;
  }
  return false;
}

/// Check if a string is a valid email
bool isValidEmail(String email) {
  if (isNullOrEmpty(email)) return false;
  final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
  return emailRegex.hasMatch(email);
}

// ========== BUSINESS HELPERS ==========

/// Calculate profit based on selling price and cost price
double calculateProfit(double sellingPrice, double costPrice) {
  return sellingPrice - costPrice;
}

/// Calculate profit margin percentage
double calculateProfitMargin(double sellingPrice, double costPrice) {
  if (sellingPrice <= 0) return 0;
  final profit = calculateProfit(sellingPrice, costPrice);
  return (profit / sellingPrice) * 100;
}

/// Calculate total from quantity and price
double calculateTotal(int quantity, double price) {
  return quantity * price;
}

/// Generate invoice number
/// Format: INV-YYYYMMDD-XXXX
String generateInvoiceNumber() {
  final now = DateTime.now();
  final datePart = DateFormat('yyyyMMdd').format(now);
  final randomPart = (DateTime.now().millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');
  return 'INV-$datePart-$randomPart';
}

/// Get the current week range
String getCurrentWeekRange() {
  final now = DateTime.now();
  final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
  final endOfWeek = startOfWeek.add(const Duration(days: 6));
  return '${formatDateShort(startOfWeek)} - ${formatDateShort(endOfWeek)}';
}

/// Get the current month name
String getCurrentMonthName() {
  return DateFormat('MMMM yyyy').format(DateTime.now());
}

/// Get month name from date
String getMonthName(DateTime date) {
  return DateFormat('MMMM yyyy').format(date);
}

// ========== STRING HELPERS ==========

/// Capitalize first letter of each word
String capitalizeWords(String text) {
  if (isNullOrEmpty(text)) return '';
  return text.split(' ').map((word) {
    if (word.isEmpty) return word;
    return word[0].toUpperCase() + word.substring(1).toLowerCase();
  }).join(' ');
}

/// Truncate text with ellipsis
String truncateText(String text, int maxLength) {
  if (text.length <= maxLength) return text;
  return '${text.substring(0, maxLength)}...';
}

/// Get initials from name (e.g., "John Doe" -> "JD")
String getInitials(String name) {
  if (isNullOrEmpty(name)) return '?';
  final parts = name.trim().split(' ');
  if (parts.length == 1) {
    return parts[0][0].toUpperCase();
  }
  return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
}

/// Mask phone number (e.g., "09123456789" -> "0912****789")
String maskPhoneNumber(String phone) {
  if (isNullOrEmpty(phone)) return '';
  if (phone.length < 7) return phone;
  final prefix = phone.substring(0, 4);
  final suffix = phone.substring(phone.length - 3);
  return '$prefix****$suffix';
}

/// Get ordinal suffix for numbers (1st, 2nd, 3rd, 4th)
String getOrdinalSuffix(int number) {
  if (number >= 11 && number <= 13) {
    return 'th';
  }
  switch (number % 10) {
    case 1:
      return 'st';
    case 2:
      return 'nd';
    case 3:
      return 'rd';
    default:
      return 'th';
  }
}

// ========== COLOR HELPERS ==========

/// Get color based on balance amount
Color getBalanceColor(double balance) {
  if (balance <= 0) return Colors.green;
  if (balance < 500) return Colors.orange;
  return Colors.red;
}

/// Get color based on stock level
Color getStockColor(int stock, int reorderLevel) {
  if (stock <= 0) return Colors.red;
  if (stock <= reorderLevel) return Colors.orange;
  return Colors.green;
}

/// Get background color for low stock
Color getLowStockBackgroundColor(int stock, int reorderLevel) {
  if (stock <= 0) return Colors.red.shade100;
  if (stock <= reorderLevel) return Colors.orange.shade100;
  return Colors.transparent;
}

/// Get color based on profit (positive green, negative red)
Color getProfitColor(double profit) {
  if (profit >= 0) return Colors.green;
  return Colors.red;
}

/// Get status color based on payment method
Color getPaymentMethodColor(String paymentMethod) {
  switch (paymentMethod.toLowerCase()) {
    case 'cash':
      return Colors.green;
    case 'gcash':
      return Colors.blue;
    case 'utang':
      return Colors.orange;
    default:
      return Colors.grey;
  }
}

// ========== UI HELPERS ==========

/// Show a snackbar message
void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

/// Show a success message (green)
void showSuccessMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: Colors.green,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}

/// Show an error message (red)
void showErrorMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: Colors.red,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Show a warning message (orange)
void showWarningMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: Colors.orange,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

/// Show a loading dialog
void showLoadingDialog(BuildContext context, {String? message}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(message ?? 'Loading...'),
        ],
      ),
    ),
  );
}

/// Hide the loading dialog
void hideLoadingDialog(BuildContext context) {
  if (Navigator.canPop(context)) {
    Navigator.pop(context);
  }
}

/// Show a confirmation dialog
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmText = 'Yes',
  String cancelText = 'No',
  bool isDanger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelText),
        ),
        ElevatedButton(
          style: isDanger
              ? ElevatedButton.styleFrom(backgroundColor: Colors.red)
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmText),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Show an info dialog
Future<void> showInfoDialog(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  await showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

// ========== FILE SIZE HELPERS ==========

/// Format file size in bytes to human readable
/// Example: 1234567 -> "1.2 MB"
String formatFileSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
}

// ========== CATEGORY HELPERS ==========

/// Get Tagalog translation for expense category
String getTagalogCategory(String category) {
  switch (category) {
    case 'Rent':
      return 'Upa';
    case 'Electricity':
      return 'Kuryente';
    case 'Water':
      return 'Tubig';
    case 'Salary':
      return 'Sweldo';
    case 'Supplies':
      return 'Supplies';
    case 'Repairs':
      return 'Ayos';
    case 'Transport':
      return 'Transportasyon';
    case 'Taxes':
      return 'Buwis';
    case 'License':
      return 'Lisensya';
    case 'Other':
      return 'Iba pa';
    default:
      return category;
  }
}

/// Get icon for expense category
IconData getCategoryIcon(String category) {
  switch (category) {
    case 'Rent':
      return Icons.home;
    case 'Electricity':
      return Icons.bolt;
    case 'Water':
      return Icons.water_drop;
    case 'Salary':
      return Icons.people;
    case 'Supplies':
      return Icons.inventory;
    case 'Repairs':
      return Icons.build;
    case 'Transport':
      return Icons.directions_car;
    case 'Taxes':
      return Icons.receipt;
    case 'License':
      return Icons.assignment;
    default:
      return Icons.money_off;
  }
}

// ========== PRODUCT CATEGORY HELPERS ==========

/// Get available product categories
List<String> getProductCategories() {
  return [
    'All',
    'Noodles',
    'Canned Goods',
    'Drinks',
    'Snacks',
    'Rice',
    'Cooking Oil',
    'Condiments',
    'Personal Care',
    'Household',
    'Others',
  ];
}

/// Get Tagalog translation for product category
String getProductCategoryTagalog(String category) {
  switch (category) {
    case 'Noodles':
      return 'Noodles';
    case 'Canned Goods':
      return 'De-lata';
    case 'Drinks':
      return 'Inumin';
    case 'Snacks':
      return 'Meryenda';
    case 'Rice':
      return 'Bigas';
    case 'Cooking Oil':
      return 'Mantika';
    case 'Condiments':
      return 'Pampalasa';
    case 'Personal Care':
      return 'Pansariling Gamot';
    case 'Household':
      return 'Pambahay';
    case 'Others':
      return 'Iba pa';
    default:
      return category;
  }
}

// ========== PAYMENT METHOD HELPERS ==========

/// Get available payment methods
List<String> getPaymentMethods() {
  return ['cash', 'gcash', 'utang'];
}

/// Get display name for payment method
String getPaymentMethodDisplay(String method, String language) {
  if (language == 'en') {
    switch (method) {
      case 'cash':
        return 'Cash';
      case 'gcash':
        return 'GCash';
      case 'utang':
        return 'Utang';
      default:
        return method;
    }
  } else {
    switch (method) {
      case 'cash':
        return 'Cash';
      case 'gcash':
        return 'GCash';
      case 'utang':
        return 'Utang';
      default:
        return method;
    }
  }
}

// ========== DATE RANGE HELPERS ==========

/// Get start of day (midnight)
DateTime getStartOfDay(DateTime date) {
  return DateTime(date.year, date.month, date.day);
}

/// Get end of day (11:59:59 PM)
DateTime getEndOfDay(DateTime date) {
  return DateTime(date.year, date.month, date.day, 23, 59, 59);
}

/// Check if a date is today
bool isToday(DateTime date) {
  final now = DateTime.now();
  return date.year == now.year && date.month == now.month && date.day == now.day;
}

/// Check if a date is this week
bool isThisWeek(DateTime date) {
  final now = DateTime.now();
  final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
  final endOfWeek = startOfWeek.add(const Duration(days: 6));
  return date.isAfter(startOfWeek) && date.isBefore(endOfWeek);
}

/// Check if a date is this month
bool isThisMonth(DateTime date) {
  final now = DateTime.now();
  return date.year == now.year && date.month == now.month;
}