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
