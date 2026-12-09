import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/app_database.dart';
import '../providers/app_providers.dart';

/// Bilingual UI strings supporting English ('en') and full Bangla ('bn').
class AppStrings {
  const AppStrings(this.isBn);

  final bool isBn;

  static AppStrings of(AppSetting? settings) =>
      AppStrings((settings?.languageCode ?? 'en') == 'bn');

  String get appName => isBn ? 'স্পেন্ডার' : 'Spendar';
  String get navHome => isBn ? 'হোম' : 'Home';
  String get navTxns => isBn ? 'লেনদেন' : 'Txns';
  String get navPeople => isBn ? 'মানুষ' : 'People';
  String get navWallets => isBn ? 'ওয়ালেট' : 'Wallets';

  // Home
  String get safeToSpendToday =>
      isBn ? 'আজ নিরাপদ খরচ' : 'Safe to spend today';
  String get spentToday => isBn ? 'আজকের খরচ' : 'Spent today';
  String get cleanSlateToday =>
      isBn ? 'আজ এখনো কোনো খরচ হয়নি' : 'Clean slate today';
  String get loggedToday =>
      isBn ? 'আজকের নথিভুক্ত খরচ' : 'Logged so far today';
  String get setDailyPace =>
      isBn ? 'দৈনিক সীমা সেট করুন →' : 'Set daily pace →';
  String get quickActions => isBn ? 'দ্রুত কাজ' : 'Quick actions';
  String get needsAttention => isBn ? 'নজর দিন' : 'Needs attention';
  String get wallets => isBn ? 'ওয়ালেট' : 'Wallets';
  String get peopleNet => isBn ? 'মানুষের হিসাব' : 'People net';
  String get netWorth => isBn ? 'নিট সম্পদ' : 'Net worth';
  String get settled => isBn ? 'শোধ' : 'Settled';
  String get seeAll => isBn ? 'সব দেখুন' : 'See all';
  String get goals => isBn ? 'লক্ষ্য' : 'Goals';
  String get recurring => isBn ? 'নিয়মিত বিল' : 'Recurring';
  String get addGoal => isBn ? 'লক্ষ্য যোগ' : 'Add goal';
  String get allClear => isBn ? 'সব ঠিক আছে' : 'All clear';
  String get recentActivity => isBn ? 'সাম্প্রতিক লেনদেন' : 'Recent activity';
  String get today => isBn ? 'আজ' : 'Today';
  String get yesterday => isBn ? 'গতকাল' : 'Yesterday';
  String get showBalances => isBn ? 'ব্যালেন্স ও হিসাব দেখুন' : 'Wallets & flow';
  String get hideBalances => isBn ? 'সংক্ষেপ করুন' : 'Hide summary';
  String get maskBalancesTooltip =>
      isBn ? 'ব্যালেন্স লুকান / দেখান' : 'Mask balances';
  String get emptyLedgerTitle =>
      isBn ? 'আপনার খাতা প্রস্তুত' : 'Your ledger is open';
  String get emptyLedgerSubtitle => isBn
      ? 'আজকের গতি দেখতে ৩ সেকেন্ডে প্রথম খরচ বা আয় লিখুন।'
      : 'Log your first spend or income in 3 seconds to see today\'s pace.';
  String get logFirstEntry => isBn ? 'প্রথম এন্ট্রি লিখুন' : 'Log First Entry';

  // Quick actions
  String get expense => isBn ? 'খরচ' : 'Expense';
  String get income => isBn ? 'আয়' : 'Income';
  String get transfer => isBn ? 'ট্রান্সফার' : 'Transfer';
  String get people => isBn ? 'মানুষ' : 'People';

  // Transactions & Trash
  String get transactions => isBn ? 'লেনদেন' : 'Transactions';
  String get trash => isBn ? 'ট্র্যাশ (৩০ দিন)' : 'Trash (30 days)';
  String get movedToTrash => isBn ? 'ট্র্যাশে পাঠানো হয়েছে' : 'Moved to Trash';
  String get moveToTrashShort => isBn ? 'ট্র্যাশ' : 'Trash';
  String get repeatEntry => isBn ? 'আবার লিখুন' : 'Repeat';
  String get undo => isBn ? 'ফিরিয়ে আনুন' : 'Undo';
  String get restore => isBn ? 'পুনরুদ্ধার' : 'Restore';
  String get deleteForever => isBn ? 'স্থায়ীভাবে মুছুন' : 'Delete Forever';
  String get emptyTrash => isBn ? 'ট্র্যাশ খালি করুন' : 'Empty Trash';
  String get exportCsv => isBn ? 'CSV এক্সপোর্ট' : 'Export CSV';
  String get exportPdf => isBn ? 'PDF স্টেটমেন্ট' : 'PDF Statement';

  // Wallets & Archive
  String get totalLiquidBalance =>
      isBn ? 'মোট নগদ ও ব্যাংক ব্যালেন্স' : 'TOTAL LIQUID BALANCE';
  String get addWallet => isBn ? 'ওয়ালেট যোগ' : 'Add Wallet';
  String get archiveWallet => isBn ? 'ওয়ালেট আর্কাইভ' : 'Archive Wallet';
  String get archivedWallets =>
      isBn ? 'আর্কাইভ করা ওয়ালেট' : 'Archived Wallets';
  String get unarchive => isBn ? 'পুনরায় চালু' : 'Unarchive';

  // Analytics & Smarter Insights
  String get analytics => isBn ? 'বিশ্লেষণ' : 'Analytics';
  String get monthlyReview => isBn ? 'মাসিক পর্যালোচনা ও অন্তর্দৃষ্টি' : 'Monthly Review & Insights';
  String get avgDailySpend => isBn ? 'গড় দৈনিক খরচ' : 'Avg daily spend';
  String get monthForecast => isBn ? 'মাস শেষে সম্ভাব্য খরচ' : 'End-of-month forecast';
  String get vsLastMonth => isBn ? 'গত মাসের তুলনায়' : 'vs last month';
  String get topPayees => isBn ? 'শীর্ষ খরচ / খাত' : 'Top payees & items';
  String get unusualSpend => isBn ? 'অস্বাভাবিক খরচের সতর্কতা' : 'Unusual spend alerts';
  String get netSavings => isBn ? 'নিট সঞ্চয়' : 'Net Savings';
  String get activityHeatmap =>
      isBn ? 'বার্ষিক অ্যাক্টিভিটি হিটম্যাপ' : 'Activity Heatmap (1 Year)';

  // Settings
  String get settings => isBn ? 'সেটিংস' : 'Settings';
  String get primaryCurrency => isBn ? 'প্রধান মুদ্রা' : 'Primary Currency';
  String get theme => isBn ? 'থিম' : 'Theme';
  String get language => isBn ? 'ভাষা / Language' : 'Language / ভাষা';
  String get banglaDigitsLabel =>
      isBn ? 'বাংলা সংখ্যা ব্যবহার করুন (০১২৩)' : 'Use Bangla Digits (০১২৩)';
  String get privacyModeLabel =>
      isBn ? 'ব্যালেন্স মাস্ক করুন (প্রাইভেসি মোড)' : 'Mask Balances (Privacy Mode)';
  String get dailyCheckInReminder =>
      isBn ? 'দৈনিক চেক-ইন রিমাইন্ডার' : 'Daily Check-in Reminder';
  String get monthlyBudgets => isBn ? 'মাসিক বাজেট' : 'Monthly Budgets';
  String get recurringBills =>
      isBn ? 'নিয়মিত বিল ও বেতন' : 'Recurring Bills & Salary';
  String get savingsGoals => isBn ? 'সঞ্চয় লক্ষ্য' : 'Savings Goals';
  String get cashRealityOptIn =>
      isBn ? 'সাপ্তাহিক ক্যাশ মিলিয়ে নেওয়া' : 'Weekly Cash Check-in';
  String get cashRealitySubtitle => isBn
      ? 'হোম স্ক্রিনে ৭ দিন পরপর নগদ ব্যালেন্স মিলিয়ে নেওয়ার কার্ড দেখান'
      : 'Opt-in card on Home every 7 days to verify cash on hand';
  String get weeklyMysteryAudit =>
      isBn ? 'সাপ্তাহিক মিস্ট্রি অডিট' : 'Weekly Mystery Audit';
  String get weeklyMysteryAuditSubtitle => isBn
      ? 'হোম স্ক্রিনে রবিবারের খরচের ধরন বিশ্লেষণ দেখান'
      : 'Opt-in Sunday spending pattern insight on Home';
  String get categories => isBn ? 'ক্যাটাগরি' : 'Categories';
  String get tags => isBn ? 'ট্যাগসমূহ' : 'Tags';
  String get backupRestore =>
      isBn ? 'ব্যাকআপ, রিস্টোর ও এক্সপোর্ট' : 'Backup, Restore & Export';
  String get appLock =>
      isBn ? 'অ্যাপ লক (PIN / বায়োমেট্রিক)' : 'App Lock (PIN / Biometric)';
  String get appLockSubtitle => isBn
      ? 'অ্যাপ লক অন থাকলে স্ক্রিনশট ও রিসেন্ট অ্যাপ প্রিভিউ ব্লক থাকবে'
      : 'Blocks screenshots & recent-apps preview while enabled';
  String get advanced => isBn ? 'অ্যাডভান্সড টুলস' : 'Advanced';
  String get recalculateBalances =>
      isBn ? 'সব ব্যালেন্স রিক্যালকুলেট করুন' : 'Recalculate All Balances';
  String get sendTestNotification =>
      isBn ? 'টেস্ট নোটিফিকেশন পাঠান' : 'Send Test Notification';
}

final appStringsProvider = Provider<AppStrings>((ref) {
  final settings = ref.watch(settingsStreamProvider).value;
  return AppStrings.of(settings);
});
