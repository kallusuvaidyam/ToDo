import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../providers/todo_provider.dart';

class ArchivedTasksScreen extends ConsumerWidget {
  const ArchivedTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todosAsync = ref.watch(allTodosStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Archived Tasks')),
      body: todosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (todos) {
          final archived = todos
              .where((t) => t.isArchived && !t.isDeleted)
              .toList()
            ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          if (archived.isEmpty) {
            return const EmptyState(
              icon: Icons.archive_outlined,
              title: 'No archived tasks',
              message: 'Tasks you archive will appear here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.md),
            itemCount: archived.length,
            separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.xs),
            itemBuilder: (context, i) {
              final task = archived[i];
              return Card(
                child: ListTile(
                  title: Text(
                    task.title,
                    style: context.text.bodyLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    task.notes?.isNotEmpty == true
                        ? task.notes!
                        : 'Archived task',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Restore',
                        icon: const Icon(Icons.unarchive_outlined),
                        onPressed: () async {
                          await ref
                              .read(todoControllerProvider.notifier)
                              .restore(task.id);
                          if (context.mounted) {
                            context.showSnack('Task restored');
                          }
                        },
                      ),
                      IconButton(
                        tooltip: 'Move to trash',
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          color: context.colors.error,
                        ),
                        onPressed: () async {
                          await ref
                              .read(todoControllerProvider.notifier)
                              .delete(task.id);
                          if (context.mounted) {
                            context.showSnack('Moved to trash');
                          }
                        },
                      ),
                    ],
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
