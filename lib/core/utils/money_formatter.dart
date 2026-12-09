import 'package:intl/intl.dart';

/// Pure integer minor-unit money conversion and formatting utilities.
class MoneyFormatter {
  const MoneyFormatter._();

  static const _banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

  /// Converts ASCII digits '0'..'9' in [input] to Bangla digits '০'..'৯'.
  static String toBanglaDigits(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 48 && code <= 57) {
        buf.write(_banglaDigits[code - 48]);
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  /// Normalizes Bangla digits '০'..'৯' in [input] back to ASCII '0'..'9'.
  static String normalizeDigits(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final code = input.codeUnitAt(i);
      if (code >= 0x09E6 && code <= 0x09EF) {
        buf.writeCharCode(48 + (code - 0x09E6));
      } else {
        buf.writeCharCode(code);
      }
    }
    return buf.toString();
  }

  static int _factor(int decimalDigits) {
    var factor = 1;
    for (var i = 0; i < decimalDigits; i++) {
      factor *= 10;
    }
    return factor;
  }

  /// Parses user input such as "1250.50", "1,250.5", "১২৫০", or "-40" into minor units.
  /// Returns null if invalid.
  static int? parseToMinorUnits(String raw, {int decimalDigits = 2}) {
    final cleaned = normalizeDigits(raw)
        .trim()
        .replaceAll(',', '')
        .replaceAll(' ', '');
    if (cleaned.isEmpty) return null;

    final negative = cleaned.startsWith('-');
    final unsigned = negative || cleaned.startsWith('+')
        ? cleaned.substring(1)
        : cleaned;
    if (unsigned.isEmpty) return null;

    final parts = unsigned.split('.');
    if (parts.length > 2) return null;

    final wholeStr = parts[0].isEmpty ? '0' : parts[0];
    if (!RegExp(r'^\d+$').hasMatch(wholeStr)) return null;
    final whole = int.tryParse(wholeStr);
    if (whole == null) return null;

    var frac = 0;
    if (decimalDigits > 0 && parts.length == 2) {
      final fracRaw = parts[1];
      if (fracRaw.isNotEmpty && !RegExp(r'^\d+$').hasMatch(fracRaw)) {
        return null;
      }
      final padded = fracRaw.padRight(decimalDigits, '0');
      final truncated = padded.substring(0, decimalDigits);
      frac = int.tryParse(truncated) ?? 0;
    } else if (decimalDigits == 0 && parts.length == 2 && parts[1].isNotEmpty) {
      if (!RegExp(r'^\d+$').hasMatch(parts[1])) return null;
    }

    final total = whole * _factor(decimalDigits) + frac;
    return negative ? -total : total;
  }

  /// Formats integer minor units into a currency display string.
  static String format(
    int minorUnits, {
    required String symbol,
    int decimalDigits = 2,
    bool showPlusSign = false,
    bool compact = false,
    bool banglaDigits = false,
  }) {
    final factor = _factor(decimalDigits);
    final isNeg = minorUnits < 0;
    final absVal = minorUnits.abs();
    final major = absVal / factor;

    String formattedNumber;
    if (compact && major >= 1000) {
      formattedNumber = NumberFormat.compact().format(major);
    } else if (compact) {
      final compactPattern = decimalDigits > 0 ? '#,##0.##' : '#,##0';
      formattedNumber = NumberFormat(compactPattern).format(major);
    } else {
      final pattern = decimalDigits > 0
          ? '#,##0.${'0' * decimalDigits}'
          : '#,##0';
      formattedNumber = NumberFormat(pattern).format(major);
    }

    if (banglaDigits) {
      formattedNumber = toBanglaDigits(formattedNumber);
    }

    final sign = isNeg ? '-' : (showPlusSign && minorUnits > 0 ? '+' : '');
    return '$sign$symbol $formattedNumber';
  }

  /// Converts minor units to editable text (e.g., 125050 -> "1250.50", 125000 -> "1250").
  static String toEditableString(int minorUnits, {int decimalDigits = 2}) {
    final factor = _factor(decimalDigits);
    if (decimalDigits == 0) return minorUnits.toString();
    final isNeg = minorUnits < 0;
    final absVal = minorUnits.abs();
    final whole = absVal ~/ factor;
    final frac = absVal % factor;
    final sign = isNeg ? '-' : '';
    if (frac == 0) return '$sign$whole';
    final fracStr = frac
        .toString()
        .padLeft(decimalDigits, '0')
        .replaceAll(RegExp(r'0+$'), '');
    return '$sign$whole.$fracStr';
  }
}
