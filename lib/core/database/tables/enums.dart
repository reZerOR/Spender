enum WalletType {
  cash('cash', 'Hand Cash', 'cash'),
  bank('bank', 'Bank Account', 'bank'),
  mobileWallet('mobile_wallet', 'Mobile Wallet', 'mobile'),
  card('card', 'Card', 'card'),
  savings('savings', 'Savings', 'savings'),
  other('other', 'Other', 'wallet');

  const WalletType(this.dbValue, this.label, this.defaultIcon);

  final String dbValue;
  final String label;
  final String defaultIcon;

  static WalletType fromDb(String value) => WalletType.values.firstWhere(
    (e) => e.dbValue == value,
    orElse: () => WalletType.other,
  );
}

enum CategoryKind {
  expense('expense', 'Expense'),
  income('income', 'Income');

  const CategoryKind(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static CategoryKind fromDb(String value) => CategoryKind.values.firstWhere(
    (e) => e.dbValue == value,
    orElse: () => CategoryKind.expense,
  );
}

enum TxType {
  expense('expense', 'Expense'),
  income('income', 'Income'),
  transfer('transfer', 'Transfer'),
  lend('lend', 'Gave (Lent)'),
  borrow('borrow', 'Took (Borrowed)'),
  repayIn('repay_in', 'Got Paid Back'),
  repayOut('repay_out', 'Paid Back'),
  adjustment('adjustment', 'Adjustment');

  const TxType(this.dbValue, this.label);

  final String dbValue;
  final String label;

  bool get isPeopleType =>
      this == lend ||
      this == borrow ||
      this == repayIn ||
      this == repayOut;

  static TxType fromDb(String value) => TxType.values.firstWhere(
    (e) => e.dbValue == value,
    orElse: () => TxType.expense,
  );
}

enum RecurringFrequency {
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly'),
  yearly('yearly', 'Yearly');

  const RecurringFrequency(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static RecurringFrequency fromDb(String value) =>
      RecurringFrequency.values.firstWhere(
        (e) => e.dbValue == value,
        orElse: () => RecurringFrequency.monthly,
      );

  DateTime advanceDate(DateTime date) {
    switch (this) {
      case RecurringFrequency.weekly:
        return date.add(const Duration(days: 7));
      case RecurringFrequency.monthly:
        final nextMonth = date.month + 1;
        final year = date.year + (nextMonth - 1) ~/ 12;
        final month = ((nextMonth - 1) % 12) + 1;
        final lastDay = DateTime(year, month + 1, 0).day;
        return DateTime(
          year,
          month,
          date.day.clamp(1, lastDay),
          date.hour,
          date.minute,
        );
      case RecurringFrequency.yearly:
        final year = date.year + 1;
        final lastDay = DateTime(year, date.month + 1, 0).day;
        return DateTime(
          year,
          date.month,
          date.day.clamp(1, lastDay),
          date.hour,
          date.minute,
        );
    }
  }
}
