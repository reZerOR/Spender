class CurrencyOption {
  const CurrencyOption({
    required this.code,
    required this.symbol,
    required this.name,
    this.decimalDigits = 2,
  });

  final String code;
  final String symbol;
  final String name;
  final int decimalDigits;
}

const kCurrencyOptions = <CurrencyOption>[
  CurrencyOption(code: 'BDT', symbol: '৳', name: 'Bangladeshi Taka'),
  CurrencyOption(code: 'USD', symbol: '\$', name: 'US Dollar'),
  CurrencyOption(code: 'INR', symbol: '₹', name: 'Indian Rupee'),
  CurrencyOption(code: 'EUR', symbol: '€', name: 'Euro'),
  CurrencyOption(code: 'GBP', symbol: '£', name: 'British Pound'),
  CurrencyOption(code: 'SAR', symbol: '﷼', name: 'Saudi Riyal'),
  CurrencyOption(code: 'AED', symbol: 'د.إ', name: 'UAE Dirham'),
  CurrencyOption(code: 'MYR', symbol: 'RM', name: 'Malaysian Ringgit'),
  CurrencyOption(code: 'SGD', symbol: 'S\$', name: 'Singapore Dollar'),
  CurrencyOption(code: 'CAD', symbol: 'C\$', name: 'Canadian Dollar'),
  CurrencyOption(code: 'AUD', symbol: 'A\$', name: 'Australian Dollar'),
  CurrencyOption(code: 'PKR', symbol: '₨', name: 'Pakistani Rupee'),
  CurrencyOption(code: 'JPY', symbol: '¥', name: 'Japanese Yen', decimalDigits: 0),
];
