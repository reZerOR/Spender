import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/database/app_database.dart';
import '../../core/database/tables/enums.dart';
import '../../core/providers/app_providers.dart';

class CategoriesScreen extends ConsumerStatefulWidget {
  const CategoriesScreen({super.key});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen> {
  CategoryKind _kind = CategoryKind.expense;

  Future<void> _showCategoryForm({Category? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    var selectedIcon = existing?.iconName ?? 'other';
    var selectedColor = existing?.colorHex ?? IconCatalog.colorPalette.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(
            existing == null
                ? 'New ${_kind.label} Category'
                : 'Edit Category',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Category Name'),
                ),
                const SizedBox(height: 14),
                const Text('Icon'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: IconCatalog.icons.keys.map((name) {
                    final selected = selectedIcon == name;
                    return InkWell(
                      onTap: () => setModalState(() => selectedIcon = name),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: selected
                              ? Color(selectedColor).withValues(alpha: 0.2)
                              : null,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected
                                ? Color(selectedColor)
                                : Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Icon(
                          IconCatalog.byName(name),
                          size: 18,
                          color: selected ? Color(selectedColor) : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                const Text('Color'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: IconCatalog.colorPalette.map((hex) {
                    final selected = selectedColor == hex;
                    return InkWell(
                      onTap: () => setModalState(() => selectedColor = hex),
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: selected
                              ? Border.all(color: Colors.black, width: 2)
                              : null,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && nameCtrl.text.trim().isNotEmpty) {
      final ledger = ref.read(ledgerDaoProvider);
      if (existing == null) {
        await ledger.createCategory(
          name: nameCtrl.text,
          kind: _kind,
          colorHex: selectedColor,
          iconName: selectedIcon,
        );
      } else {
        await ledger.updateCategory(
          id: existing.id,
          name: nameCtrl.text,
          colorHex: selectedColor,
          iconName: selectedIcon,
        );
      }
    }
  }

  Future<void> _deleteCategory(Category cat, List<Category> siblings) async {
    final ledger = ref.read(ledgerDaoProvider);
    final count = await ledger.getCategoryTransactionCount(cat.id);
    if (!mounted) return;

    if (count == 0) {
      await ledger.deleteOrArchiveCategory(categoryId: cat.id);
      return;
    }

    final others = siblings.where((c) => c.id != cat.id).toList();
    int? reassignId = others.isNotEmpty ? others.first.id : null;

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('"${cat.name}" has $count transactions'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'You can archive it (keeps history intact) or move its transactions to another category:',
              ),
              if (others.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: reassignId,
                  items: others
                      .map(
                        (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => reassignId = v),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'cancel'),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, 'archive'),
              child: const Text('Archive'),
            ),
            if (others.isNotEmpty && reassignId != null)
              FilledButton(
                onPressed: () => Navigator.pop(ctx, 'reassign'),
                child: const Text('Move & Delete'),
              ),
          ],
        ),
      ),
    );

    if (action == 'archive') {
      await ledger.deleteOrArchiveCategory(categoryId: cat.id);
    } else if (action == 'reassign' && reassignId != null) {
      await ledger.deleteOrArchiveCategory(
        categoryId: cat.id,
        reassignToCategoryId: reassignId,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final catsAsync = _kind == CategoryKind.expense
        ? ref.watch(expenseCategoriesProvider)
        : ref.watch(incomeCategoriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            onPressed: () => _showCategoryForm(),
            icon: const Icon(LucideIcons.plus),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: SegmentedButton<CategoryKind>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: CategoryKind.expense,
                  label: Text('Expense'),
                ),
                ButtonSegment(
                  value: CategoryKind.income,
                  label: Text('Income'),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() => _kind = v.first),
            ),
          ),
          Expanded(
            child: catsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (cats) => ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: cats.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final c = cats[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            Color(c.colorHex).withValues(alpha: 0.16),
                        child: Icon(
                          IconCatalog.byName(c.iconName),
                          color: Color(c.colorHex),
                        ),
                      ),
                      title: Text(c.name),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(LucideIcons.pencil, size: 19),
                            onPressed: () => _showCategoryForm(existing: c),
                          ),
                          IconButton(
                            icon: const Icon(LucideIcons.trash2, size: 19),
                            onPressed: () => _deleteCategory(c, cats),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
