import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/money_text.dart';

class HiddenWalletsScreen extends ConsumerWidget {
  const HiddenWalletsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hiddenAsync = ref.watch(hiddenWalletsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Hidden Wallets')),
      body: hiddenAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (wallets) {
          if (wallets.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: LucideIcons.eye,
                  title: 'No hidden wallets',
                  subtitle:
                      'Wallets you hide instead of deleting will appear here so you can restore them anytime.',
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: wallets.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final w = wallets[i];
              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(w.colorHex).withValues(alpha: 0.16),
                    child: Icon(
                      IconCatalog.byName(w.iconName),
                      color: Color(w.colorHex),
                    ),
                  ),
                  title: Text(w.name),
                  subtitle: MoneyText(w.currentBalance),
                  trailing: FilledButton.tonal(
                    onPressed: () => ref
                        .read(ledgerDaoProvider)
                        .setWalletHidden(w.id, false),
                    child: const Text('Restore'),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
