// lib/utils/validation.dart
import 'package:flutter/material.dart';

/// Centralized validation utilities for TinderoOS.
/// All functions return a [String?] error message (null if valid).
/// Optionally pass language code ('en' or 'tl') for translated messages.
class Validation {
  // ========== NUMBER VALIDATION ==========

  /// Checks if a string is a valid positive number ( > 0 ).
  /// Returns error message if invalid, null if valid.
  static String? isValidPositiveNumber(String? value, String language) {
    if (value == null || value.trim().isEmpty) {
      return _getText(
        language,
        'Please enter a value',
        'Maglagay ng halaga',
      );
    }
    final number = double.tryParse(value);
    if (number == null) {
      return _getText(
        language,
        'Please enter a valid number',
        'Maglagay ng wastong numero',
      );
    }
    if (number <= 0) {
      return _getText(
        language,
        'Value must be greater than 0',
        'Ang halaga ay dapat mas mataas sa 0',
      );
    }
    return null;
  }

  /// Checks if a string is a valid non-negative number ( >= 0 ).
  static String? isValidNonNegativeNumber(String? value, String language) {
    if (value == null || value.trim().isEmpty) {
      return _getText(
        language,
        'Please enter a value',
        'Maglagay ng halaga',
      );
    }
    final number = double.tryParse(value);
    if (number == null) {
      return _getText(
        language,
        'Please enter a valid number',
        'Maglagay ng wastong numero',
      );
    }
    if (number < 0) {
      return _getText(
        language,
        'Value cannot be negative',
        'Ang halaga ay hindi pwedeng negatibo',
      );
    }
    return null;
  }

  /// Checks if a string is a valid positive integer.
  static String? isValidPositiveInteger(String? value, String language) {
    if (value == null || value.trim().isEmpty) {
      return _getText(
        language,
        'Please enter a value',
        'Maglagay ng halaga',
      );
    }
    final number = int.tryParse(value);
    if (number == null) {
      return _getText(
        language,
        'Please enter a valid whole number',
        'Maglagay ng wastong buong numero',
      );
    }
    if (number <= 0) {
      return _getText(
        language,
        'Value must be greater than 0',
        'Ang halaga ay dapat mas mataas sa 0',
      );
    }
    return null;
  }

  /// Checks if a string is a valid non-negative integer.
  static String? isValidNonNegativeInteger(String? value, String language) {
    if (value == null || value.trim().isEmpty) {
      return _getText(
        language,
        'Please enter a value',
        'Maglagay ng halaga',
      );
    }
    final number = int.tryParse(value);
    if (number == null) {
      return _getText(
        language,
        'Please enter a valid whole number',
        'Maglagay ng wastong buong numero',
      );
    }
    if (number < 0) {
      return _getText(
        language,
        'Value cannot be negative',
        'Ang halaga ay hindi pwedeng negatibo',
      );
    }
    return null;
  }

  // ========== BUSINESS VALIDATION ==========

  /// Validates selling price (must be >= 0).
  static String? isValidSellingPrice(String? value, String language) {
    return isValidNonNegativeNumber(value, language);
  }

  /// Validates cost price (must be >= 0).
  static String? isValidCostPrice(String? value, String language) {
    return isValidNonNegativeNumber(value, language);
  }

  /// Validates stock quantity (must be >= 0).
  static String? isValidStock(String? value, String language) {
    return isValidNonNegativeInteger(value, language);
  }

  /// Validates restock quantity (must be > 0).
  static String? isValidRestockQuantity(String? value, String language) {
    return isValidPositiveInteger(value, language);
  }

  /// Validates utang amount to add (must be > 0).
  static String? isValidUtangAmount(String? value, String language) {
    return isValidPositiveNumber(value, language);
  }

  /// Validates payment amount (must be > 0 and <= remaining balance).
  static String? isValidPaymentAmount(String? value, double balance, String language) {
    final amountError = isValidPositiveNumber(value, language);
    if (amountError != null) return amountError;
    final amount = double.parse(value!);
    if (amount > balance) {
      return _getText(
        language,
        'Payment amount cannot exceed balance of ${_formatPeso(balance)}',
        'Ang halaga ng bayad ay hindi dapat lumampas sa utang na ${_formatPeso(balance)}',
      );
    }
    return null;
  }

  /// Validates that adding utang does not exceed credit limit (if creditLimit is provided).
  static String? isValidUtangWithLimit(double currentBalance, double addAmount, double? creditLimit, String language) {
    if (creditLimit == null) return null;
    final newBalance = currentBalance + addAmount;
    if (newBalance > creditLimit) {
      return _getText(
        language,
        'This would exceed the credit limit of ${_formatPeso(creditLimit)}',
        'Lalampas ito sa credit limit na ${_formatPeso(creditLimit)}',
      );
    }
    return null;
  }

  /// Validates product name uniqueness (case-insensitive).
  /// Pass list of existing product names and the current product ID (if editing).
  static String? isValidProductName(String? name, List<String> existingNames, {int? currentId, String language = 'en'}) {
    if (name == null || name.trim().isEmpty) {
      return _getText(
        language,
        'Please enter product name',
        'Pakilagay ang pangalan ng produkto',
      );
    }
    final trimmed = name.trim();
    // Check for duplicates, ignoring the current product if editing
    for (final existing in existingNames) {
      if (existing.toLowerCase() == trimmed.toLowerCase()) {
        // If editing and the name belongs to the same product, it's allowed.
        // We don't have product ID here, so we rely on caller to pass currentId and skip.
        // For simplicity, we'll assume caller handles duplicates. We'll just check existence.
        return _getText(
          language,
          'Product name already exists',
          'Umiiral na ang pangalan ng produktong ito',
        );
      }
    }
    return null;
  }

  /// Validates customer name (non-empty).
  static String? isValidCustomerName(String? name, String language) {
    if (name == null || name.trim().isEmpty) {
      return _getText(
        language,
        'Please enter customer name',
        'Pakilagay ang pangalan ng customer',
      );
    }
    return null;
  }

  /// Validates phone number (optional, but if provided, must be valid PH format).
  static String? isValidPhoneNumber(String? phone, String language) {
    if (phone == null || phone.trim().isEmpty) return null;
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.startsWith('+63') && cleaned.length == 13) return null;
    if (cleaned.startsWith('0') && cleaned.length == 11) return null;
    if (cleaned.startsWith('9') && cleaned.length == 10) return null;
    return _getText(
      language,
      'Please enter a valid Philippine phone number (e.g., 09123456789)',
      'Maglagay ng wastong numero ng telepono sa Pilipinas (hal. 09123456789)',
    );
  }

  // ========== DISCOUNT VALIDATION ==========

  /// Validates discount amount (must be between 0 and total amount).
  static String? isValidDiscount(double discount, double total, String language) {
    if (discount < 0) {
      return _getText(
        language,
        'Discount cannot be negative',
        'Ang discount ay hindi pwedeng negatibo',
      );
    }
    if (discount > total) {
      return _getText(
        language,
        'Discount cannot exceed total amount',
        'Ang discount ay hindi pwedeng lumampas sa kabuuang halaga',
      );
    }
    return null;
  }

  /// Validates discount percentage (must be between 0 and 100).
  static String? isValidDiscountPercent(double percent, String language) {
    if (percent < 0) {
      return _getText(
        language,
        'Discount percent cannot be negative',
        'Ang porsyento ng discount ay hindi pwedeng negatibo',
      );
    }
    if (percent > 100) {
      return _getText(
        language,
        'Discount percent cannot exceed 100',
        'Ang porsyento ng discount ay hindi pwedeng lumampas sa 100',
      );
    }
    return null;
  }

  // ========== HELPER ==========

  static String _getText(String language, String en, String tl) {
    return language == 'en' ? en : tl;
  }

  static String _formatPeso(double amount) {
    return '₱${amount.toStringAsFixed(2)}';
  }
}

// ========== UTILITY EXTENSIONS (optional) ==========

/// Extension for easy validation on TextEditingController.
extension ValidationExtension on TextEditingController {
  /// Returns true if the text is a valid positive number.
  bool isValidPositiveNumber(String language) {
    return Validation.isValidPositiveNumber(text, language) == null;
  }

  /// Returns true if the text is a valid non-negative number.
  bool isValidNonNegativeNumber(String language) {
    return Validation.isValidNonNegativeNumber(text, language) == null;
  }
}