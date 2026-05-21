import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/empty_state.dart';
import '../../../../shared/widgets/loading_skeleton.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../achievements/presentation/providers/achievement_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../categories/domain/entities/category_entity.dart';
import '../../../categories/presentation/providers/category_provider.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/todo_entity.dart';
import '../providers/todo_provider.dart';
import '../widgets/advanced_filter_sheet.dart';
import '../widgets/todo_filter_bar.dart';
import '../widgets/todo_list_item.dart';

// ---------------------------------------------------------------------------
// HomeScreen
// ---------------------------------------------------------------------------

// Riverpod:- App ka data/state(jo data time ke saath change hota hai) ko manage karne ke liye use hota hai.
// ConsumerStatefulWidget Riverpod ka widget hai. Ye StatefulWidget + ConsumerWidget dono ka combination hota hai.
// StatefulWidget:- jiska data change ho sakta hai. ex -> counter value change
// When is a StatefulWidget used? :- jab widget ke andar changing data ho. ex -> form input, animation, timers, toggle button, API loading state, controller handling isme setState Stateless me use nahi hota hai Stateful me use hota hai.
// ConsumerWidget:- ConsumerWidget Riverpod ka widget hai. Ye provider ka data read/watch karne ke liye use hota hai.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final Set<String> _selectedTodoIds = <String>{};

  bool get _isSelectionMode => _selectedTodoIds.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final todos = ref.watch(advancedFilteredTodosProvider);
    final stats = ref.watch(todoStatsProvider);
    final user = ref.watch(currentUserProvider);
    final filter = ref.watch(todoFilterProvider);
    final streak = ref.watch(currentStreakProvider);
    final advFilter = ref.watch(advancedFilterProvider);
    final visibleTodos =
        (todos.valueOrNull ?? const <dynamic>[]).cast<TodoEntity>();

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ── AppBar ──────────────────────────────────────────────────────
            SliverAppBar(
              leading: _isSelectionMode
                  ? IconButton(
                      onPressed: _clearSelection,
                      icon: const Icon(Icons.close_rounded),
                    )
                  : null,
              floating: true,
              titleSpacing: AppSpacing.lg,
              title: _isSelectionMode
                  ? Text('${_selectedTodoIds.length} selected')
                  : Row(
                      children: [
                        UserAvatar(
                          initials: user?.initials ?? 'U',
                          photoUrl: user?.photoUrl,
                          radius: 20,
                          fontSize: context.text.titleMedium?.fontSize,
                        ),
                        AppSpacing.hMd,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _greeting(),
                                style: context.text.bodySmall?.copyWith(
                                  color: context.colors.onSurface.withValues(
                                    alpha: 0.6,
                                  ),
                                ),
                              ),
                              Text(
                                user?.displayName ?? 'Welcome',
                                style: context.text.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        _FilterButton(isActive: advFilter.isActive),
                        IconButton(
                          onPressed: () => context.push('/settings'),
                          icon: const Icon(Icons.settings_outlined),
                        ),
                      ],
                    ),
              actions: _isSelectionMode
                  ? [
                      PopupMenuButton<_SelectionAction>(
                        icon: const Icon(Icons.more_vert_rounded),
                        tooltip: 'More options',
                        onSelected: (action) {
                          switch (action) {
                            case _SelectionAction.selectAll:
                              _toggleSelectAll(visibleTodos);
                            case _SelectionAction.export:
                              _exportSelectedTodosAsJson(visibleTodos);
                            case _SelectionAction.share:
                              _shareSelectedTodos(visibleTodos);
                            case _SelectionAction.delete:
                              _deleteSelectedTodos(visibleTodos);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: _SelectionAction.selectAll,
                            child: _ActionItem(
                              icon: Icons.select_all_rounded,
                              label: 'Select all',
                            ),
                          ),
                          const PopupMenuItem(
                            value: _SelectionAction.export,
                            child: _ActionItem(
                              icon: Icons.file_download_outlined,
                              label: 'Export as JSON',
                            ),
                          ),
                          const PopupMenuItem(
                            value: _SelectionAction.share,
                            child: _ActionItem(
                              icon: Icons.share_outlined,
                              label: 'Share',
                            ),
                          ),
                          const PopupMenuDivider(),
                          const PopupMenuItem(
                            value: _SelectionAction.delete,
                            child: _ActionItem(
                              icon: Icons.delete_outline_rounded,
                              label: 'Delete',
                              isDestructive: true,
                            ),
                          ),
                        ],
                      ),
                    ]
                  : null,
            ),

            // ── Stats row ───────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: _StatsRow(
                  pending: stats.pending,
                  today: stats.today,
                  overdue: stats.overdue,
                  completed: stats.completed,
                ),
              ),
            ),

            // ── Streak mini-card ─────────────────────────────────────────────
            if (streak > 0)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.amber.shade700,
                            Colors.orange.shade600,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: AppRadius.brPill,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.amber.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            '🔥',
                            style: TextStyle(fontSize: 18),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$streak day streak!',
                            style: context.text.labelLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

            SliverToBoxAdapter(child: AppSpacing.vSm),

            // ── Filter bar ──────────────────────────────────────────────────
            const SliverToBoxAdapter(child: TodoFilterBar()),

            // ── Active advanced-filter indicator ─────────────────────────────
            if (advFilter.isActive)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.xs,
                    AppSpacing.lg,
                    0,
                  ),
                  child: Row(
                    children: [
                      Chip(
                        visualDensity: VisualDensity.compact,
                        avatar: Icon(
                          Icons.filter_list_rounded,
                          size: 16,
                          color: context.colors.onPrimaryContainer,
                        ),
                        label: Text(
                          'Filters active',
                          style: context.text.labelSmall?.copyWith(
                            color: context.colors.onPrimaryContainer,
                          ),
                        ),
                        backgroundColor: context.colors.primaryContainer,
                        side: BorderSide.none,
                        deleteIcon: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: context.colors.onPrimaryContainer,
                        ),
                        onDeleted: () =>
                            ref.read(advancedFilterProvider.notifier).clear(),
                      ),
                    ],
                  ),
                ),
              ),

            SliverToBoxAdapter(child: AppSpacing.vLg),

            // ── Task list ───────────────────────────────────────────────────
            todos.when(
              loading: () => const SliverToBoxAdapter(
                child: SizedBox(height: 400, child: TodoListSkeleton()),
              ),
              error: (e, _) => SliverFillRemaining(
                child: EmptyState(
                  icon: Icons.error_outline,
                  title: 'Could not load tasks',
                  message: '$e',
                  actionLabel: 'Retry',
                  onAction: () => ref.invalidate(todosStreamProvider),
                ),
              ),
              data: (list) {
                if (list.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: _emptyForFilter(context, filter),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.huge * 1.5,
                  ),
                  sliver: SliverList.separated(
                    itemCount: list.length,
                    separatorBuilder: (_, __) => AppSpacing.vMd,
                    itemBuilder: (_, i) {
                      final todo = list[i] as TodoEntity;
                      return TodoListItem(
                        todo: todo,
                        isSelected: _selectedTodoIds.contains(todo.id),
                        onTap: () => _isSelectionMode
                            ? _toggleSelection(todo.id)
                            : context.push('/task/${todo.id}'),
                        onLongPress: () => _toggleSelection(todo.id),
                        onToggle: () async {
                          unawaited(HapticFeedback.lightImpact());
                          await ref
                              .read(todoControllerProvider.notifier)
                              .toggleComplete(todo);
                        },
                        onDelete: () async {
                          await ref
                              .read(todoControllerProvider.notifier)
                              .delete(todo.id);
                          if (context.mounted) {
                            context.showSnack('Moved to trash');
                          }
                        },
                        onPin: () {
                          ref
                              .read(todoControllerProvider.notifier)
                              .togglePin(todo)
                              .ignore();
                        },
                        onArchive: () async {
                          await ref
                              .read(todoControllerProvider.notifier)
                              .archive(todo);
                          if (context.mounted) {
                            context.showSnack('Archived');
                          }
                        },
                      );
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),

      // ── FAB — Quick Add (NLP input) ────────────────────────────────────────
      // floatingActionButton:- This is the floating button shown at the bottom-right of the screen in Flutter.
      floatingActionButton: _isSelectionMode
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _showAddTaskSheet(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Task'),
            ),
    );
  }

  // ── Add-task bottom sheet ─────────────────────────────────────────────────

  void _showAddTaskSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      builder: (_) => const _AddTaskSheet(),
    );
  }

  // ── Helper methods ─────────────────────────────────────────────────────────

  Widget _emptyForFilter(BuildContext context, TodoFilter filter) {
    switch (filter) {
      case TodoFilter.all:
        return const EmptyState(
          icon: Icons.task_alt_rounded,
          title: 'All clear!',
          message:
              'You have no pending tasks. Tap the + button to add your first one.',
        );
      case TodoFilter.today:
        return const EmptyState(
          icon: Icons.wb_sunny_outlined,
          title: 'Nothing for today',
          message: 'Enjoy your day — or get a head start on tomorrow.',
        );
      case TodoFilter.upcoming:
        return const EmptyState(
          icon: Icons.event_outlined,
          title: 'No upcoming tasks',
          message: 'Schedule a task to see it here.',
        );
      case TodoFilter.completed:
        return const EmptyState(
          icon: Icons.celebration_outlined,
          title: 'No completed tasks yet',
          message: 'Finish a task to start building momentum.',
        );
      case TodoFilter.overdue:
        return const EmptyState(
          icon: Icons.verified_rounded,
          title: 'No overdue tasks',
          message: 'You\'re on top of everything. Nice work.',
        );
    }
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Late night';
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  void _toggleSelection(String id) {
    setState(() {
      if (_selectedTodoIds.contains(id)) {
        _selectedTodoIds.remove(id);
      } else {
        _selectedTodoIds.add(id);
      }
    });
  }

  void _clearSelection() {
    setState(_selectedTodoIds.clear);
  }

  void _toggleSelectAll(List<TodoEntity> visibleTodos) {
    setState(() {
      if (_selectedTodoIds.length == visibleTodos.length) {
        _selectedTodoIds.clear();
      } else {
        _selectedTodoIds
          ..clear()
          ..addAll(visibleTodos.map((todo) => todo.id));
      }
    });
  }

  Future<void> _deleteSelectedTodos(List<TodoEntity> visibleTodos) async {
    final selected = visibleTodos
        .where((todo) => _selectedTodoIds.contains(todo.id))
        .toList();
    if (selected.isEmpty) return;

    final count = selected.length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete tasks?'),
        content: Text(
          count == 1
              ? 'Are you sure you want to delete this task? It will be moved to Trash.'
              : 'Are you sure you want to delete $count tasks? They will be moved to Trash.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    for (final todo in selected) {
      await ref.read(todoControllerProvider.notifier).delete(todo.id);
    }

    if (!mounted) return;
    _clearSelection();
    context.showSnack('$count task(s) moved to trash');
  }

  Future<void> _shareSelectedTodos(List<TodoEntity> visibleTodos) async {
    // Share ONLY the actually selected todos.
    // Using visibleTodos alone can hide selected items when filters/search change.
    final selected = visibleTodos
        .where((todo) => _selectedTodoIds.contains(todo.id))
        .toList();
    if (selected.isEmpty) return;

    final text = selected
        .map(
          (todo) => [
            todo.title,
            if (todo.notes?.isNotEmpty == true) todo.notes!,
          ].join('\n'),
        )
        .join('\n\n');

    await Share.share(
      text,
      subject: '${selected.length} task(s) from Premium Todo',
    );
  }

  Future<void> _exportSelectedTodosAsJson(
    List<TodoEntity> visibleTodos,
  ) async {
    final selected = visibleTodos
        .where((t) => _selectedTodoIds.contains(t.id))
        .toList();
    if (selected.isEmpty) return;

    final jsonString = const JsonEncoder.withIndent('  ').convert(
      selected.map(_todoToJsonMap).toList(),
    );

    try {
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/tasks_${DateTime.now().millisecondsSinceEpoch}.json',
      );
      await file.writeAsString(jsonString);

      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/json')],
        subject: 'Tasks Export (${selected.length} tasks)',
      );
      _clearSelection();
    } catch (e) {
      if (mounted) context.showSnack('Export failed: $e', isError: true);
    }
  }

  static Map<String, dynamic> _todoToJsonMap(TodoEntity todo) {
    return {
      'title': todo.title,
      'description': todo.notes,
      'status': _statusOf(todo),
      'priority': todo.priority.label,
      'dueDate': todo.dueDate?.toIso8601String().split('T').first,
      'completedAt': todo.completedAt?.toIso8601String(),
      'tags': todo.tags,
      'hasSubtasks': todo.hasSubtasks,
    };
  }

  static String _statusOf(TodoEntity todo) {
    if (todo.isCompleted) return 'Completed';
    if (todo.isOverdue) return 'Overdue';
    if (todo.dueDate != null) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final dueDay = DateTime(
        todo.dueDate!.year,
        todo.dueDate!.month,
        todo.dueDate!.day,
      );
      if (dueDay == today) return 'Today';
      return 'Upcoming';
    }
    return 'Pending';
  }
}

// ---------------------------------------------------------------------------
// Filter button with active-state badge
// ---------------------------------------------------------------------------

class _FilterButton extends ConsumerWidget {
  final bool isActive;

  const _FilterButton({required this.isActive});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: 'Filters',
      onPressed: () => showAdvancedFilterSheet(context),
      icon: isActive
          ? Badge(
              label: const Text(''),
              smallSize: 8,
              child: const Icon(Icons.filter_list_rounded),
            )
          : const Icon(Icons.filter_list_rounded),
    );
  }
}

// ---------------------------------------------------------------------------
// Add-task bottom sheet
// ---------------------------------------------------------------------------

class _AddTaskSheet extends ConsumerStatefulWidget {
  const _AddTaskSheet();

  @override
  ConsumerState<_AddTaskSheet> createState() => _AddTaskSheetState();
}

class _AddTaskSheetState extends ConsumerState<_AddTaskSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _selectedCategoryId;
  TaskPriority _selectedPriority = TaskPriority.none;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    if (_selectedDate == null) {
      context.showSnack('Pick a date before choosing time', isError: true);
      return;
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedTime = picked);
  }

  Future<void> _submit() async {
    final title = _titleController.text.trim();
    final description = _descriptionController.text.trim();
    if (title.isEmpty) return;

    setState(() => _isSubmitting = true);
    try {
      DateTime? dueDate;
      if (_selectedDate != null) {
        dueDate = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime?.hour ?? 0,
          _selectedTime?.minute ?? 0,
        );
      }

      final result = await ref.read(todoControllerProvider.notifier).create(
            title: title,
            notes: description.isEmpty ? null : description,
            dueDate: dueDate,
            reminder: dueDate,
            categoryId: _selectedCategoryId,
            priority: _selectedPriority,
          );

      if (!mounted) return;

      final error = result.fold<String?>((f) => f.message, (_) => null);
      if (error != null) {
        context.showSnack(error, isError: true);
        return;
      }

      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).pop();
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('Task created'),
          duration: Duration(seconds: 2),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final categories = ref.watch(categoriesStreamProvider).valueOrNull ??
        const <CategoryEntity>[];
    final canSubmit = !_isSubmitting && _titleController.text.trim().isNotEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.92),
      child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: AppSpacing.md),
              decoration: BoxDecoration(
                color: context.colors.onSurface.withValues(alpha: 0.2),
                borderRadius: AppRadius.brPill,
              ),
            ),
          ),
          Text(
            'Add Task',
            style: context.text.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          AppSpacing.vXs,
          Text(
            'Add your task details manually and save when ready.',
            style: context.text.bodySmall?.copyWith(
              color: context.colors.onSurface.withValues(alpha: 0.6),
            ),
          ),
          AppSpacing.vLg,
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Title',
              prefixIcon: Icon(Icons.title_rounded),
            ),
          ),
          AppSpacing.vMd,
          TextField(
            controller: _descriptionController,
            minLines: 3,
            maxLines: 5,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
              prefixIcon: Icon(Icons.notes_rounded),
            ),
          ),
          AppSpacing.vMd,
          // Category + Priority on same row
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  initialValue: _selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                    prefixIcon: Icon(Icons.label_outline_rounded, size: 18),
                    isDense: true,
                  ),
                  // Button shows only text to avoid overflow in narrow space.
                  selectedItemBuilder: (_) => [
                    const Text('None', overflow: TextOverflow.ellipsis),
                    ...categories.map(
                      (cat) => Text(
                        cat.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('None'),
                    ),
                    ...categories.map(
                      (cat) => DropdownMenuItem<String?>(
                        value: cat.id,
                        child: Row(
                          children: [
                            Icon(cat.icon, size: 16, color: cat.color),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                cat.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _selectedCategoryId = v),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DropdownButtonFormField<TaskPriority>(
                  initialValue: _selectedPriority,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Priority',
                    prefixIcon: Icon(Icons.flag_outlined, size: 18),
                    isDense: true,
                  ),
                  // Button shows only text to avoid overflow in narrow space.
                  selectedItemBuilder: (_) => TaskPriority.values
                      .map(
                        (p) => Text(
                          p.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                      .toList(),
                  items: TaskPriority.values
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Row(
                            children: [
                              Icon(p.icon, size: 14, color: p.color),
                              const SizedBox(width: 6),
                              Text(p.label),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPriority = v);
                  },
                ),
              ),
            ],
          ),
          AppSpacing.vMd,
          // Date + Time on same row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    _selectedDate == null
                        ? 'Date'
                        : _formatDate(_selectedDate!),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (_selectedDate != null) ...[
                const SizedBox(width: 2),
                SizedBox(
                  width: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    tooltip: 'Clear date',
                    onPressed: () => setState(() {
                      _selectedDate = null;
                      _selectedTime = null;
                    }),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule_rounded, size: 16),
                  label: Text(
                    _selectedTime == null
                        ? 'Time'
                        : _formatTime(_selectedTime!),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (_selectedTime != null) ...[
                const SizedBox(width: 2),
                SizedBox(
                  width: 32,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    iconSize: 16,
                    tooltip: 'Clear time',
                    onPressed: () => setState(() => _selectedTime = null),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ],
          ),
          AppSpacing.vLg,
          FilledButton.icon(
            onPressed: canSubmit ? _submit : null,
            icon: _isSubmitting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colors.onPrimary,
                    ),
                  )
                : const Icon(Icons.check_rounded),
            label: const Text('Create Task'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    ),
    );
  }

  String _formatDate(DateTime date) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatMediumDate(date);
  }

  String _formatTime(TimeOfDay time) {
    final localizations = MaterialLocalizations.of(context);
    return localizations.formatTimeOfDay(time);
  }
}

// ---------------------------------------------------------------------------
// Stats row
// ---------------------------------------------------------------------------

class _StatsRow extends StatelessWidget {
  final int pending;
  final int today;
  final int overdue;
  final int completed;

  const _StatsRow({
    required this.pending,
    required this.today,
    required this.overdue,
    required this.completed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatCard(
          label: 'Today',
          value: today,
          color: context.colors.primary,
          icon: Icons.today_rounded,
        ),
        AppSpacing.hSm,
        _StatCard(
          label: 'Overdue',
          value: overdue,
          color: context.colors.error,
          icon: Icons.warning_amber_rounded,
        ),
        AppSpacing.hSm,
        _StatCard(
          label: 'Done',
          value: completed,
          color: Colors.green.shade600,
          icon: Icons.check_circle_outline_rounded,
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        label: '$value $label',
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: AppRadius.brLg,
            border: Border.all(color: color.withValues(alpha: 0.18)),
          ),
          child: ExcludeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '$value',
                        style: context.text.titleLarge?.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: context.text.bodySmall?.copyWith(
                    color: context.colors.onSurface.withValues(alpha: 0.7),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Selection-mode popup menu helpers
// ---------------------------------------------------------------------------

enum _SelectionAction { selectAll, export, share, delete }

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDestructive;

  const _ActionItem({
    required this.icon,
    required this.label,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? Theme.of(context).colorScheme.error : null;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 12),
        Text(label, style: TextStyle(color: color)),
      ],
    );
  }
}
