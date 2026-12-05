import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/icon_catalog.dart';
import '../../core/providers/app_providers.dart';
import '../../core/widgets/money_text.dart';

class TagsScreen extends ConsumerWidget {
  const TagsScreen({super.key});

  Future<void> _addTag(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    var colorHex = IconCatalog.colorPalette.first;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Tag'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Tag name',
                  prefixText: '#',
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: IconCatalog.colorPalette.map((hex) {
                  return InkWell(
                    onTap: () => setState(() => colorHex = hex),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: colorHex == hex
                            ? Border.all(color: Colors.black, width: 2)
                            : null,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && ctrl.text.trim().isNotEmpty) {
      await ref.read(ledgerDaoProvider).createTag(
            name: ctrl.text.replaceAll('#', '').trim(),
            colorHex: colorHex,
          );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(tagsStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tags'),
        actions: [
          IconButton(
            onPressed: () => _addTag(context, ref),
            icon: const Icon(LucideIcons.plus),
          ),
        ],
      ),
      body: tagsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (tags) {
          if (tags.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: EmptyStateCard(
                  icon: LucideIcons.tag,
                  title: 'No tags yet',
                  subtitle:
                      'Create tags like #trip, #office, or #family to group transactions across categories.',
                  action: FilledButton(
                    onPressed: () => _addTag(context, ref),
                    child: const Text('Create Tag'),
                  ),
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: tags.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, i) {
              final t = tags[i];
              return Card(
                child: ListTile(
                  leading: Icon(LucideIcons.tag, color: Color(t.colorHex)),
                  title: Text('#${t.name}'),
                  trailing: IconButton(
                    icon: const Icon(LucideIcons.trash2),
                    onPressed: () =>
                        ref.read(ledgerDaoProvider).deleteTag(t.id),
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
