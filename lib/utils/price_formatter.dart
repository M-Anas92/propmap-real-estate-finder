/// Formats PKR amounts the way Pakistani property sites do:
/// 45000000 -> "4.50 Crore", 8500000 -> "85.00 Lakh", 55000 -> "55,000".
class PriceFormatter {
  PriceFormatter._();

  static const int lakh = 100000;
  static const int crore = 10000000;

  /// Amount without the "PKR" prefix.
  static String short(int price) {
    if (price >= crore) return '${(price / crore).toStringAsFixed(2)} Crore';
    if (price >= lakh) return '${(price / lakh).toStringAsFixed(2)} Lakh';
    return withCommas(price);
  }

  /// "PKR 4.50 Crore"
  static String pkr(int price) => 'PKR ${short(price)}';

  /// 1234567 -> "1,234,567"
  static String withCommas(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
