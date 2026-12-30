/// Supported trip currencies (no conversion; integer minor units).
enum AppCurrency {
  inr(code: 'INR', symbol: '₹', label: 'Indian Rupee'),
  usd(code: 'USD', symbol: r'$', label: 'US Dollar'),
  eur(code: 'EUR', symbol: '€', label: 'Euro'),
  gbp(code: 'GBP', symbol: '£', label: 'British Pound');

  const AppCurrency({
    required this.code,
    required this.symbol,
    required this.label,
  });

  final String code;
  final String symbol;
  final String label;

  String get chipLabel => '$symbol $code';

  static AppCurrency fromCode(String code) {
    for (final c in AppCurrency.values) {
      if (c.code == code.toUpperCase()) return c;
    }
    return AppCurrency.inr;
  }

  /// Formats integer minor units (paise/cents) with grouping.
  ///
  /// Uses Indian numbering (`₹21,100`, `₹1,25,000`) for INR and standard
  /// thousands grouping (`$1,250`) for USD/EUR/GBP. Hides `.00` unless
  /// [showDecimals] is true or minor units are non-zero.
  String format(
    int minorUnits, {
    bool showSign = false,
    bool showZeroDecimals = false,
    bool includeSymbol = true,
  }) {
    final isNegative = minorUnits < 0;
    final abs = minorUnits.abs();
    final major = abs ~/ 100;
    final minor = abs % 100;

    final grouped = this == AppCurrency.inr
        ? _groupIndian(major)
        : _groupStandard(major);
    final decimals = (minor > 0 || showZeroDecimals)
        ? '.${minor.toString().padLeft(2, '0')}'
        : '';
    final sign = isNegative
        ? '-'
        : (showSign && minorUnits > 0 ? '+' : '');
    final sym = includeSymbol ? symbol : '';
    return '$sign$sym$grouped$decimals';
  }

  static String _groupIndian(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final lastThree = s.substring(s.length - 3);
    var rest = s.substring(0, s.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) {
      parts.insert(0, rest);
    }
    return '${parts.join(',')},$lastThree';
  }

  static String _groupStandard(int value) {
    final s = value.toString();
    if (s.length <= 3) return s;
    final parts = <String>[];
    var i = s.length;
    while (i > 3) {
      parts.insert(0, s.substring(i - 3, i));
      i -= 3;
    }
    parts.insert(0, s.substring(0, i));
    return parts.join(',');
  }
}
