import 'package:expense_track/core/utils/money_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyFormatter', () {
    test('parses valid decimal and whole numbers into minor units', () {
      expect(MoneyFormatter.parseToMinorUnits('100'), 10000);
      expect(MoneyFormatter.parseToMinorUnits('1,250.5'), 125050);
      expect(MoneyFormatter.parseToMinorUnits('49.99'), 4999);
      expect(MoneyFormatter.parseToMinorUnits('-25.75'), -2575);
      expect(MoneyFormatter.parseToMinorUnits('0.05'), 5);
      expect(MoneyFormatter.parseToMinorUnits('500', decimalDigits: 0), 500);
    });

    test('rejects invalid inputs', () {
      expect(MoneyFormatter.parseToMinorUnits(''), isNull);
      expect(MoneyFormatter.parseToMinorUnits('abc'), isNull);
      expect(MoneyFormatter.parseToMinorUnits('12.3.4'), isNull);
      expect(MoneyFormatter.parseToMinorUnits('-'), isNull);
    });

    test('formats minor units cleanly', () {
      expect(MoneyFormatter.format(125050, symbol: '৳'), '৳ 1,250.50');
      expect(
        MoneyFormatter.format(-5000, symbol: '\$', showPlusSign: true),
        '-\$ 50.00',
      );
      expect(
        MoneyFormatter.format(5000, symbol: '\$', showPlusSign: true),
        '+\$ 50.00',
      );
      expect(
        MoneyFormatter.format(500, symbol: '¥', decimalDigits: 0),
        '¥ 500',
      );
      expect(
        MoneyFormatter.format(4199000, symbol: '৳', decimalDigits: 2, compact: true),
        '৳ 42K',
      );
      expect(
        MoneyFormatter.format(30000, symbol: '৳', decimalDigits: 2, compact: true),
        '৳ 300',
      );
    });

    test('converts minor units to editable string', () {
      expect(MoneyFormatter.toEditableString(125000), '1250');
      expect(MoneyFormatter.toEditableString(125050), '1250.5');
      expect(MoneyFormatter.toEditableString(125005), '1250.05');
    });

    test('supports Bangla digits formatting and parsing', () {
      expect(
        MoneyFormatter.format(125050, symbol: '৳', banglaDigits: true),
        '৳ ১,২৫০.৫০',
      );
      expect(MoneyFormatter.parseToMinorUnits('১২৫০.৫০'), 125050);
    });
  });
}
