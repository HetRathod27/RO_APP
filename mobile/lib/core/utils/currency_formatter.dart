import 'package:intl/intl.dart';

/// Formatter for financial amounts stored as integer paise in the backend.
/// 1 INR = 100 paise. Never uses double calculations for monetary math.
class CurrencyFormatter {
  /// Converts an amount in integer paise (e.g. 150000 or "150000") to formatted INR string: ₹1,500.00
  static String formatPaise(dynamic paise) {
    if (paise == null) return '₹0.00';
    int paiseInt = 0;
    if (paise is int) {
      paiseInt = paise;
    } else if (paise is String) {
      paiseInt = int.tryParse(paise) ?? 0;
    } else if (paise is BigInt) {
      paiseInt = paise.toInt();
    }
    final isNegative = paiseInt < 0;
    final absPaise = paiseInt.abs();
    final rupees = absPaise ~/ 100;
    final remainingPaise = absPaise % 100;
    final paiseStr = remainingPaise.toString().padLeft(2, '0');
    final formattedRupees = NumberFormat('#,##,##0', 'en_IN').format(rupees);
    final prefix = isNegative ? '-₹' : '₹';
    return '$prefix$formattedRupees.$paiseStr';
  }

  /// Parses user-entered rupees (e.g. "150.50" or "150") to integer paise (15050).
  static int rupeesToPaise(String rupeesText) {
    final clean = rupeesText.replaceAll('₹', '').replaceAll(',', '').trim();
    if (clean.isEmpty) return 0;
    final parts = clean.split('.');
    final wholeRupees = int.tryParse(parts[0]) ?? 0;
    int paise = wholeRupees * 100;
    if (parts.length > 1) {
      String fraction = parts[1];
      if (fraction.length == 1) fraction += '0';
      if (fraction.length > 2) fraction = fraction.substring(0, 2);
      paise += int.tryParse(fraction) ?? 0;
    }
    return paise;
  }
}

