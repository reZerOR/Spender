import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

class IconCatalog {
  const IconCatalog._();

  static const Map<String, IconData> icons = {
    // Wallets
    'wallet': LucideIcons.wallet,
    'cash': LucideIcons.banknote,
    'bank': LucideIcons.landmark,
    'mobile': LucideIcons.smartphone,
    'card': LucideIcons.creditCard,
    'savings': LucideIcons.piggyBank,
    'vault': LucideIcons.lock,

    // Expense Categories
    'food': LucideIcons.utensils,
    'groceries': LucideIcons.shoppingBasket,
    'transport': LucideIcons.bus,
    'fuel': LucideIcons.fuel,
    'bills': LucideIcons.receiptText,
    'rent': LucideIcons.house,
    'shopping': LucideIcons.shoppingBag,
    'health': LucideIcons.heartPulse,
    'entertainment': LucideIcons.film,
    'education': LucideIcons.graduationCap,
    'gift': LucideIcons.gift,
    'travel': LucideIcons.plane,
    'phone_bill': LucideIcons.wifi,
    'other': LucideIcons.layoutGrid,

    // Income Categories
    'salary': LucideIcons.briefcase,
    'business': LucideIcons.store,
    'freelance': LucideIcons.laptop,
    'bonus': LucideIcons.star,
    'profit': LucideIcons.trendingUp,
  };

  static IconData byName(String name) =>
      icons[name] ?? LucideIcons.layoutGrid;

  static const List<int> colorPalette = [
    0xFFCC785C, // Terracotta (Primary)
    0xFF3E9454, // Emerald
    0xFF3C8D7D, // Teal
    0xFF2563EB, // Cobalt
    0xFF7C3AED, // Plum
    0xFFD97706, // Amber
    0xFFC64545, // Coral Red
    0xFF0F766E, // Deep Pine
    0xFF6C6A64, // Warm Slate
    0xFF9A3412, // Burnt Sienna
  ];
}
