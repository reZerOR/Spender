class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.name,
    required this.kind,
    required this.iconName,
    required this.colorHex,
    required this.sortOrder,
  });

  final String name;
  final String kind; // 'expense' | 'income'
  final String iconName;
  final int colorHex;
  final int sortOrder;
}

const kDefaultCategories = <DefaultCategorySeed>[
  // Expense
  DefaultCategorySeed(name: 'Food & Dining', kind: 'expense', iconName: 'food', colorHex: 0xFFCC785C, sortOrder: 1),
  DefaultCategorySeed(name: 'Groceries', kind: 'expense', iconName: 'groceries', colorHex: 0xFF3E9454, sortOrder: 2),
  DefaultCategorySeed(name: 'Transport', kind: 'expense', iconName: 'transport', colorHex: 0xFF2563EB, sortOrder: 3),
  DefaultCategorySeed(name: 'Bills & Utilities', kind: 'expense', iconName: 'bills', colorHex: 0xFFD97706, sortOrder: 4),
  DefaultCategorySeed(name: 'Rent & Housing', kind: 'expense', iconName: 'rent', colorHex: 0xFF9A3412, sortOrder: 5),
  DefaultCategorySeed(name: 'Shopping', kind: 'expense', iconName: 'shopping', colorHex: 0xFF7C3AED, sortOrder: 6),
  DefaultCategorySeed(name: 'Health', kind: 'expense', iconName: 'health', colorHex: 0xFFC64545, sortOrder: 7),
  DefaultCategorySeed(name: 'Entertainment', kind: 'expense', iconName: 'entertainment', colorHex: 0xFF0F766E, sortOrder: 8),
  DefaultCategorySeed(name: 'Education', kind: 'expense', iconName: 'education', colorHex: 0xFF3C8D7D, sortOrder: 9),
  DefaultCategorySeed(name: 'Gift', kind: 'expense', iconName: 'gift', colorHex: 0xFFCC785C, sortOrder: 10),
  DefaultCategorySeed(name: 'Other Expense', kind: 'expense', iconName: 'other', colorHex: 0xFF6C6A64, sortOrder: 11),

  // Income
  DefaultCategorySeed(name: 'Salary', kind: 'income', iconName: 'salary', colorHex: 0xFF3E9454, sortOrder: 1),
  DefaultCategorySeed(name: 'Business', kind: 'income', iconName: 'business', colorHex: 0xFF3C8D7D, sortOrder: 2),
  DefaultCategorySeed(name: 'Freelance', kind: 'income', iconName: 'freelance', colorHex: 0xFF2563EB, sortOrder: 3),
  DefaultCategorySeed(name: 'Bonus', kind: 'income', iconName: 'bonus', colorHex: 0xFFD97706, sortOrder: 4),
  DefaultCategorySeed(name: 'Profit / Interest', kind: 'income', iconName: 'profit', colorHex: 0xFF0F766E, sortOrder: 5),
  DefaultCategorySeed(name: 'Gift Received', kind: 'income', iconName: 'gift', colorHex: 0xFFCC785C, sortOrder: 6),
  DefaultCategorySeed(name: 'Other Income', kind: 'income', iconName: 'other', colorHex: 0xFF6C6A64, sortOrder: 7),
];
