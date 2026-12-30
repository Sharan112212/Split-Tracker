/// Pure-string decimal parsers producing exact integer minor units / basis points.
///
/// Avoids floating-point rounding bugs (e.g. `19.99 * 100` becoming `1998.999...`).
abstract final class MoneyInput {
  /// Parses a currency amount string like `"1,250.50"` or `"4500"` into minor
  /// units (paise/cents). Returns `null` if invalid or has more than 2 decimals.
  static int? parseMinorUnits(String raw, {bool allowZero = false}) {
    final cleaned = raw
        .trim()
        .replaceAll(',', '')
        .replaceAll('₹', '')
        .replaceAll(r'$', '')
        .replaceAll('€', '')
        .replaceAll('£', '')
        .replaceAll(' ', '');
    if (cleaned.isEmpty) return null;
    if (cleaned.startsWith('-')) return null;

    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final wholeStr = match.group(1)!;
    final fracStr = (match.group(2) ?? '').padRight(2, '0');
    final whole = int.tryParse(wholeStr);
    final frac = int.tryParse(fracStr);
    if (whole == null || frac == null) return null;

    final total = whole * 100 + frac;
    if (!allowZero && total <= 0) return null;
    return total;
  }

  /// Parses a percentage string like `"33.33"` or `"40"` into integer basis
  /// points where `100.00% == 10000`. Returns `null` if invalid.
  static int? parseBasisPoints(String raw, {bool allowZero = true}) {
    final cleaned = raw.trim().replaceAll('%', '').replaceAll(' ', '');
    if (cleaned.isEmpty || cleaned.startsWith('-')) return null;

    final match = RegExp(r'^(\d+)(?:\.(\d{0,2}))?$').firstMatch(cleaned);
    if (match == null) return null;

    final whole = int.tryParse(match.group(1)!);
    final frac = int.tryParse((match.group(2) ?? '').padRight(2, '0'));
    if (whole == null || frac == null) return null;

    final bps = whole * 100 + frac;
    if (!allowZero && bps <= 0) return null;
    if (bps > 10000) return null;
    return bps;
  }

  /// Formats basis points (e.g. `3333`) into a compact percent label (`33.33%`).
  static String formatPercent(int basisPoints) {
    final whole = basisPoints ~/ 100;
    final frac = basisPoints.abs() % 100;
    if (frac == 0) return '$whole%';
    final trimmedFrac = frac.toString().padLeft(2, '0').replaceFirst(
      RegExp(r'0+$'),
      '',
    );
    return '$whole.$trimmedFrac%';
  }

  /// Formats integer minor units as a plain editable decimal string (`1250`, `1250.50`).
  static String formatEditable(int minorUnits) {
    final whole = minorUnits ~/ 100;
    final minor = minorUnits.abs() % 100;
    if (minor == 0) return whole.toString();
    return '$whole.${minor.toString().padLeft(2, '0')}';
  }
}
