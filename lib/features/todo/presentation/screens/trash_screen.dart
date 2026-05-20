import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../settings/presentation/providers/settings_provider.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../providers/todo_provider.dart';

class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  static const _retentionOptions = <int?>[7, 30, 60, 90, null];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(todoControllerProvider.notifier)
          .purgeExpiredTrash(ref.read(trashAutoDeleteDaysProvider));
    });
  }

  @override
  Widget build(BuildContext context) {
    final todosAsync = ref.watch(allTodosStreamProvider);
    final retentionDays = ref.watch(trashAutoDeleteDaysProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trash'),
        actions: [
          todosAsync.when(
            data: (list) {
              final hasDeleted = list.any((t) => t.isDeleted);
              if (!hasDeleted) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => _confirmEmpty(context, ref),
                child: const Text('Empty'),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: todosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (todos) {
          final deleted = todos.where((t) => t.isDeleted).toList();
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              DropdownButtonFormField<int?>(
                initialValue: retentionDays,
                decoration: const InputDecoration(
                  labelText: 'Auto-delete trashed tasks after',
                  prefixIcon: Icon(Icons.auto_delete_outlined),
                ),
                items: _retentionOptions
                    .map(
                      (days) => DropdownMenuItem<int?>(
                        value: days,
                        child: Text(days == null ? 'Never' : '$days days'),
                      ),
                    )
                    .toList(),
                onChanged: (value) async {
                  await ref
                      .read(trashAutoDeleteDaysProvider.notifier)
                      .setDays(value);
                  await ref
                      .read(todoControllerProvider.notifier)
                      .purgeExpiredTrash(value);
                  if (context.mounted) {
                    context.showSnack(
                      value == null
                          ? 'Auto-delete disabled'
                          : 'Trash will auto-delete after $value days',
                    );
                  }
                },
              ),
              AppSpacing.vMd,
              Text(
                retentionDays == null
                    ? 'Trashed tasks will stay until you delete them manually.'
                    : 'Tasks older than $retentionDays days in trash are auto-deleted.',
                style: context.text.bodySmall?.copyWith(
                  color: context.colors.onSurface.withValues(alpha: 0.7),
                ),
              ),
              AppSpacing.vLg,
              if (deleted.isEmpty)
                const EmptyState(
                  icon: Icons.delete_outline,
                  title: 'Trash is empty',
                  message: 'Deleted tasks will appear here.',
                )
              else
                ...deleted.map((task) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          task.title,
                          style: context.text.bodyLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: (task.notes == null || task.notes!.isEmpty)
                            ? null
                            : Text(
                                task.notes!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Restore',
                              icon: const Icon(Icons.restore),
                              onPressed: () => ref
                                  .read(todoControllerProvider.notifier)
                                  .restore(task.id),
                            ),
                            IconButton(
                              tooltip: 'Delete forever',
                              icon: Icon(
                                Icons.delete_forever_outlined,
                                color: context.colors.error,
                              ),
                              onPressed: () =>
                                  _confirmPermanent(context, ref, task.id),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmEmpty(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Empty trash?'),
        content: const Text(
          'This will permanently delete all tasks in the trash. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Empty'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(todoControllerProvider.notifier).emptyTrash();
    }
  }

  Future<void> _confirmPermanent(
    BuildContext context,
    WidgetRef ref,
    String id,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete forever?'),
        content: const Text('This task will be permanently removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(todoControllerProvider.notifier).permanentlyDelete(id);
    }
  }
}
