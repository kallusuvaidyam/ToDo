import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/nlp_parser_service.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../categories/domain/entities/category_entity.dart';
import '../../../categories/presentation/providers/category_provider.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/todo_entity.dart';
import '../providers/todo_provider.dart';

class TaskEditorScreen extends ConsumerStatefulWidget {
  final String? taskId;
  const TaskEditorScreen({super.key, this.taskId});

  @override
  ConsumerState<TaskEditorScreen> createState() => _TaskEditorScreenState();
}

class _TaskEditorScreenState extends ConsumerState<TaskEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _subtaskInput = TextEditingController();
  final _customMinutesController = TextEditingController();

  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  DateTime? _reminder;
  TaskPriority _priority = TaskPriority.none;
  RecurrenceType _recurrence = RecurrenceType.none;
  final List<SubtaskEntity> _subtasks = [];
  final List<String> _tags = [];

  // New fields
  String? _categoryId;
  int? _estimatedMinutes;
  bool _showCustomMinutes = false;

  // NLP state
  ParsedTaskInput? _nlpSuggestion;
  bool _nlpDismissed = false;

  bool _isEdit = false;
  bool _loading = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _title.addListener(_onTitleChanged);
    // Determine edit mode once, here, rather than inside build().
    _isEdit = widget.taskId != null && widget.taskId != 'new';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load the existing task the first time dependencies are available.
    // Using didChangeDependencies (instead of build) ensures ref is ready and
    // we are not mutating state during a build pass.
    if (_isEdit && !_initialized) {
      final existing =
          ref.read(todosStreamProvider).valueOrNull;
      if (existing != null) {
        final found = existing.where((t) => t.id == widget.taskId).toList();
        if (found.isNotEmpty) {
          _loadExisting(found.first);
          _initialized = true;
        }
      }
    }
  }

  @override
  void dispose() {
    _title.removeListener(_onTitleChanged);
    _title.dispose();
    _notes.dispose();
    _subtaskInput.dispose();
    _customMinutesController.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _title.text.trim().isNotEmpty &&
      _priority != TaskPriority.none &&
      _dueDate != null &&
      _dueTime != null;

  void _onTitleChanged() {
    // Always rebuild so the Create/Save button enables or disables correctly.
    setState(() {});

    final text = _title.text;
    if (text.length < 10 || _nlpDismissed) {
      if (_nlpSuggestion != null) {
        setState(() => _nlpSuggestion = null);
      }
      return;
    }

    final parsed = NlpParserService.instance.parse(text);
    final hasDate = parsed.dueDate != null;
    final hasTime = parsed.dueTime != null;
    final hasRecurrence = parsed.recurrence != null;

    // Only show banner when at least one field is detected AND the user
    // hasn't already set that field manually.
    final shouldShow = (hasDate && _dueDate == null) ||
        (hasTime && _dueTime == null) ||
        (hasRecurrence && _recurrence == RecurrenceType.none);

    setState(() {
      _nlpSuggestion = shouldShow ? parsed : null;
    });
  }

  void _applyNlpSuggestion() {
    if (_nlpSuggestion == null) return;
    setState(() {
      if (_nlpSuggestion!.dueDate != null && _dueDate == null) {
        _dueDate = _nlpSuggestion!.dueDate;
      }
      if (_nlpSuggestion!.dueTime != null && _dueTime == null) {
        _dueTime = _nlpSuggestion!.dueTime;
      }
      if (_nlpSuggestion!.recurrence != null &&
          _recurrence == RecurrenceType.none) {
        _recurrence = _nlpSuggestion!.recurrence!;
      }
      if (_nlpSuggestion!.estimatedMinutes != null &&
          _estimatedMinutes == null) {
        _estimatedMinutes = _nlpSuggestion!.estimatedMinutes;
      }
      _nlpSuggestion = null;
      _nlpDismissed = true;
    });
  }

  void _dismissNlpSuggestion() {
    setState(() {
      _nlpSuggestion = null;
      _nlpDismissed = true;
    });
  }

  void _loadExisting(TodoEntity todo) {
    _title.text = todo.title;
    _notes.text = todo.notes ?? '';
    _dueDate = todo.dueDate;
    _reminder = todo.reminderTime;
    _priority = todo.priority;
    _recurrence = todo.recurrence;
    _categoryId = todo.categoryId;
    _estimatedMinutes = todo.estimatedMinutes;
    _subtasks
      ..clear()
      ..addAll(todo.subtasks);
    _tags
      ..clear()
      ..addAll(todo.tags);

    // Reconstruct _dueTime from dueDate if present
    if (todo.dueDate != null) {
      final d = todo.dueDate!;
      if (d.hour != 0 || d.minute != 0) {
        _dueTime = TimeOfDay(hour: d.hour, minute: d.minute);
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    // Date and time are required (belt-and-suspenders; button is also disabled).
    if (_dueDate == null) {
      context.showSnack('Please select a due date', isError: true);
      return;
    }
    if (_dueTime == null) {
      context.showSnack('Please select a due time', isError: true);
      return;
    }

    // Reject past date+time combination.
    final combined = DateTime(
      _dueDate!.year,
      _dueDate!.month,
      _dueDate!.day,
      _dueTime!.hour,
      _dueTime!.minute,
    );
    if (combined.isBefore(DateTime.now())) {
      context.showSnack(
        'Due date & time cannot be in the past — please pick a future time',
        isError: true,
      );
      return;
    }

    setState(() => _loading = true);

    try {
      // Merge _dueTime into _dueDate if both are set.
      DateTime? effectiveDueDate = _dueDate;
      if (effectiveDueDate != null && _dueTime != null) {
        effectiveDueDate = DateTime(
          effectiveDueDate.year,
          effectiveDueDate.month,
          effectiveDueDate.day,
          _dueTime!.hour,
          _dueTime!.minute,
        );
      }

      final controller = ref.read(todoControllerProvider.notifier);
      if (_isEdit) {
        final existing =
            await ref.read(todoRepositoryProvider).getTodoById(widget.taskId!);

        // Surface fetch errors to the user instead of silently succeeding.
        final fetchFailure = existing.fold<String?>((f) => f.message, (_) => null);
        if (fetchFailure != null) {
          if (mounted) context.showSnack(fetchFailure, isError: true);
          return;
        }

        final todo = existing.getOrElse(() => throw StateError('unreachable'));
        final updated = todo.copyWith(
          title: _title.text.trim(),
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          dueDate: effectiveDueDate,
          reminderTime: _reminder,
          priority: _priority,
          recurrence: _recurrence,
          categoryId: _categoryId,
          estimatedMinutes: _estimatedMinutes,
          subtasks: List.from(_subtasks),
          tags: List.from(_tags),
          clearDueDate: effectiveDueDate == null,
          clearReminder: _reminder == null,
          clearEstimatedMinutes: _estimatedMinutes == null,
        );
        final updateResult = await controller.updateTodo(updated);
        final updateFailure =
            updateResult.fold<String?>((f) => f.message, (_) => null);
        if (updateFailure != null) {
          if (mounted) context.showSnack(updateFailure, isError: true);
          return;
        }
      } else {
        final createResult = await controller.create(
          title: _title.text.trim(),
          notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
          dueDate: effectiveDueDate,
          reminder: _reminder,
          priority: _priority,
          recurrence: _recurrence,
          categoryId: _categoryId,
          estimatedMinutes: _estimatedMinutes,
          tags: _tags,
        );
        final createFailure =
            createResult.fold<String?>((f) => f.message, (_) => null);
        if (createFailure != null) {
          if (mounted) context.showSnack(createFailure, isError: true);
          return;
        }
      }

      if (!mounted) return;
      HapticFeedback.mediumImpact().ignore();
      context.pop();
      context.showSnack(_isEdit ? 'Task updated' : 'Task created');
    } catch (e) {
      if (mounted) context.showSnack('Unexpected error: $e', isError: true);
    } finally {
      // Always release the loading state, even if an exception was thrown.
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate != null && !_dueDate!.isBefore(today)
          ? _dueDate!
          : today,
      firstDate: today,
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      final pickedDay = DateTime(picked.year, picked.month, picked.day);
      // If the user switched to today and the previously selected time is
      // already in the past, clear it so they are forced to pick a valid time.
      final timeIsStale = _dueTime != null &&
          pickedDay == today &&
          DateTime(picked.year, picked.month, picked.day,
                  _dueTime!.hour, _dueTime!.minute,)
              .isBefore(now);
      setState(() {
        _dueDate = picked;
        if (timeIsStale) _dueTime = null;
      });
      // Auto-open time picker after date is chosen if time isn't set yet.
      if (_dueTime == null && mounted) {
        await _pickDueTime();
      }
    }
  }

  Future<void> _pickDueTime() async {
    final now = DateTime.now();
    final initial = _dueTime ?? TimeOfDay.now();
    final time = await showTimePicker(context: context, initialTime: initial);
    if (time == null) return;

    // Reject times in the past when today is selected.
    if (_dueDate != null) {
      final today = DateTime(now.year, now.month, now.day);
      final selected = DateTime(
        _dueDate!.year, _dueDate!.month, _dueDate!.day,
        time.hour, time.minute,
      );
      final isToday = DateTime(_dueDate!.year, _dueDate!.month, _dueDate!.day)
          == today;
      if (isToday && selected.isBefore(now)) {
        if (mounted) {
          context.showSnack(
            'Please select a future time — ${time.format(context)} has already passed',
            isError: true,
          );
        }
        return;
      }
    }

    setState(() {
      _dueTime = time;
    });
  }

  Future<void> _pickReminder() async {
    final base = _dueDate ?? DateTime.now().add(const Duration(hours: 1));
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (time != null) {
      setState(() {
        _reminder = DateTime(
          base.year,
          base.month,
          base.day,
          time.hour,
          time.minute,
        );
      });
    }
  }

  void _addSubtask() {
    final text = _subtaskInput.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _subtasks.add(SubtaskEntity(id: const Uuid().v4(), title: text));
      _subtaskInput.clear();
    });
  }

  Future<void> _showNewCategoryDialog() async {
    final nameCtrl = TextEditingController();
    String selectedColorHex = AppConstants.defaultCategoryColors.first;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setLocal) {
            return AlertDialog(
              title: const Text('New Category'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameCtrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  AppSpacing.vMd,
                  const Text('Color'),
                  AppSpacing.vXs,
                  Wrap(
                    spacing: AppSpacing.sm,
                    children:
                        AppConstants.defaultCategoryColors.map((hex) {
                      final color = _hexToColor(hex);
                      final isSelected = selectedColorHex == hex;
                      return GestureDetector(
                        onTap: () => setLocal(() => selectedColorHex = hex),
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(
                                    color: context.colors.onSurface,
                                    width: 2,
                                  )
                                : null,
                          ),
                          child: isSelected
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    if (name.isEmpty) return;
                    Navigator.pop(ctx);
                    final result = await ref
                        .read(categoryControllerProvider.notifier)
                        .create(
                          name: name,
                          colorHex: selectedColorHex,
                          iconCodePoint: Icons.label_outline.codePoint,
                        );
                    result.fold(
                      (_) {},
                      (cat) => setState(() => _categoryId = cat.id),
                    );
                  },
                  child: const Text('Create'),
                ),
              ],
            );
          },
        );
      },
    );
    nameCtrl.dispose();
  }

  Color _hexToColor(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse(h, radix: 16) | 0xFF000000);
    } catch (_) {
      return const Color(0xFF6750A4);
    }
  }

  String _formatMinutes(int minutes) {
    if (minutes < 60) return '${minutes}min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '${h}hr' : '${h}hr ${m}min';
  }

  @override
  Widget build(BuildContext context) {
    // _isEdit and initial task loading are handled in initState /
    // didChangeDependencies — never mutate state here.

    final categories =
        ref.watch(categoriesStreamProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit task' : 'New task'),
        actions: [
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await ref
                    .read(todoControllerProvider.notifier)
                    .delete(widget.taskId!);
                if (context.mounted) {
                  context.pop();
                  context.showSnack('Moved to trash');
                }
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            // ── Title ──────────────────────────────────────────────────────
            TextFormField(
              controller: _title,
              autofocus: !_isEdit,
              textCapitalization: TextCapitalization.sentences,
              maxLength: AppConstants.maxTitleLength,
              style: context.text.titleLarge,
              decoration: const InputDecoration(
                labelText: 'Title',
                hintText: 'What needs to be done?',
              ),
              validator: Validators.taskTitle,
            ),

            // ── NLP Banner ─────────────────────────────────────────────────
            if (_nlpSuggestion != null) ...[
              AppSpacing.vXs,
              _NlpBanner(
                suggestion: _nlpSuggestion!,
                onApply: _applyNlpSuggestion,
                onDismiss: _dismissNlpSuggestion,
              ),
            ],

            AppSpacing.vMd,

            // ── Notes ──────────────────────────────────────────────────────
            TextFormField(
              controller: _notes,
              maxLines: 4,
              maxLength: AppConstants.maxNotesLength,
              decoration: const InputDecoration(
                labelText: 'Notes',
                hintText: 'Add more details (optional)',
                alignLabelWithHint: true,
              ),
            ),

            AppSpacing.vLg,

            // ── Priority ───────────────────────────────────────────────────
            const _SectionTitle('Priority'),
            AppSpacing.vSm,
            Wrap(
              spacing: AppSpacing.sm,
              children: TaskPriority.values.map((p) {
                final selected = _priority == p;
                return ChoiceChip(
                  label: Text(p.label),
                  selected: selected,
                  avatar: Icon(p.icon, size: 16, color: p.color),
                  onSelected: (_) => setState(() => _priority = p),
                );
              }).toList(),
            ),

            AppSpacing.vLg,

            // ── Category ───────────────────────────────────────────────────
            const _SectionTitle('Category'),
            AppSpacing.vSm,
            _CategoryRow(
              categories: categories,
              selectedId: _categoryId,
              onSelect: (id) => setState(() => _categoryId = id),
              onAddNew: _showNewCategoryDialog,
            ),

            AppSpacing.vLg,

            // ── Schedule ───────────────────────────────────────────────────
            const _SectionTitle('Schedule'),
            AppSpacing.vSm,
            _ChoiceTile(
              icon: Icons.event_outlined,
              label: 'Due date *',
              value: _dueDate == null
                  ? 'Required — tap to select'
                  : DateFormatter.displayDate(_dueDate!),
              valueIsHint: _dueDate == null,
              onTap: _pickDate,
              onClear: _dueDate == null
                  ? null
                  : () => setState(() {
                        _dueDate = null;
                        _dueTime = null;
                      }),
            ),
            _ChoiceTile(
              icon: Icons.access_time_outlined,
              label: 'Due time *',
              value: _dueTime == null
                  ? 'Required — tap to select'
                  : _dueTime!.format(context),
              valueIsHint: _dueTime == null,
              onTap: _pickDueTime,
              onClear: _dueTime == null
                  ? null
                  : () => setState(() => _dueTime = null),
            ),
            _ChoiceTile(
              icon: Icons.notifications_outlined,
              label: 'Reminder',
              value: _reminder == null
                  ? 'Not set'
                  : DateFormatter.displayDateTime(_reminder!),
              onTap: _pickReminder,
              onClear: _reminder == null
                  ? null
                  : () => setState(() => _reminder = null),
            ),
            _ChoiceTile(
              icon: Icons.repeat_rounded,
              label: 'Repeat',
              value: _recurrence.label,
              onTap: () async {
                final picked = await showModalBottomSheet<RecurrenceType>(
                  context: context,
                  builder: (_) => _RecurrenceSheet(current: _recurrence),
                );
                if (picked != null) {
                  setState(() {
                    _recurrence = picked;
                    _onTitleChanged();
                  });
                }
              },
            ),

            AppSpacing.vLg,

            // ── Estimated Time ─────────────────────────────────────────────
            const _SectionTitle('Estimate'),
            AppSpacing.vSm,
            _EstimateRow(
              estimatedMinutes: _estimatedMinutes,
              showCustom: _showCustomMinutes,
              customController: _customMinutesController,
              onSelect: (mins) => setState(() {
                _estimatedMinutes = mins;
                _showCustomMinutes = false;
              }),
              onClear: () => setState(() {
                _estimatedMinutes = null;
                _showCustomMinutes = false;
                _customMinutesController.clear();
              }),
              onShowCustom: () =>
                  setState(() => _showCustomMinutes = true),
              onCustomConfirm: () {
                final val = int.tryParse(_customMinutesController.text.trim());
                if (val != null && val > 0) {
                  setState(() {
                    _estimatedMinutes = val;
                    _showCustomMinutes = false;
                  });
                }
              },
              formatMinutes: _formatMinutes,
            ),

            AppSpacing.vLg,

            // ── Attachments (UI only) ──────────────────────────────────────
            const _SectionTitle('Attachments'),
            AppSpacing.vSm,
            const _AttachmentsSection(),

            AppSpacing.vLg,

            // ── Subtasks ───────────────────────────────────────────────────
            const _SectionTitle('Subtasks'),
            AppSpacing.vSm,
            ..._subtasks.asMap().entries.map((e) {
              final i = e.key;
              final s = e.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  children: [
                    Checkbox(
                      value: s.isCompleted,
                      onChanged: (v) {
                        setState(() {
                          _subtasks[i] = s.copyWith(isCompleted: v ?? false);
                        });
                      },
                    ),
                    Expanded(
                      child: Text(
                        s.title,
                        style: TextStyle(
                          decoration: s.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () =>
                          setState(() => _subtasks.removeAt(i)),
                    ),
                  ],
                ),
              );
            }),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _subtaskInput,
                    decoration: const InputDecoration(
                      hintText: 'Add subtask',
                      isDense: true,
                    ),
                    onSubmitted: (_) => _addSubtask(),
                  ),
                ),
                AppSpacing.hSm,
                IconButton.filledTonal(
                  onPressed: _addSubtask,
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),

            AppSpacing.vXxxl,
            AppButton(
              label: _isEdit ? 'Save changes' : 'Create task',
              icon: Icons.check_rounded,
              onPressed: _canSave ? _save : null,
              isLoading: _loading,
            ),
            if (!_canSave && !_isEdit) ...[
              AppSpacing.vSm,
              Text(
                _title.text.trim().isEmpty
                    ? 'Title required'
                    : _priority == TaskPriority.none
                        ? 'Select a priority to continue'
                        : _dueDate == null
                            ? 'Select a due date to continue'
                            : 'Select a due time to continue',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.error.withValues(alpha: 0.65),
                ),
              ),
            ],
            AppSpacing.vXl,
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// NLP Banner
// ─────────────────────────────────────────────────────────────────────────────

class _NlpBanner extends StatelessWidget {
  final ParsedTaskInput suggestion;
  final VoidCallback onApply;
  final VoidCallback onDismiss;

  const _NlpBanner({
    required this.suggestion,
    required this.onApply,
    required this.onDismiss,
  });

  String _buildLabel(BuildContext context) {
    final parts = <String>[];
    if (suggestion.dueDate != null) {
      parts.add(DateFormatter.displayDate(suggestion.dueDate!));
    }
    if (suggestion.dueTime != null) {
      parts.add(suggestion.dueTime!.format(context));
    }
    if (suggestion.recurrence != null) {
      parts.add(suggestion.recurrence!.label);
    }
    if (suggestion.estimatedMinutes != null) {
      final m = suggestion.estimatedMinutes!;
      final h = m ~/ 60;
      final rem = m % 60;
      parts.add(
        h > 0
            ? (rem > 0 ? '${h}h ${rem}min' : '${h}hr')
            : '${m}min',
      );
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.45),
        borderRadius: AppRadius.brMd,
        border: Border.all(
          color: colorScheme.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          const Text('💡', style: TextStyle(fontSize: 14)),
          AppSpacing.hSm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Detected: ${_buildLabel(context)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onApply,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Apply',
              style: TextStyle(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          TextButton(
            onPressed: onDismiss,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              'Dismiss',
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Estimate Row
// ─────────────────────────────────────────────────────────────────────────────

class _EstimateRow extends StatelessWidget {
  final int? estimatedMinutes;
  final bool showCustom;
  final TextEditingController customController;
  final ValueChanged<int> onSelect;
  final VoidCallback onClear;
  final VoidCallback onShowCustom;
  final VoidCallback onCustomConfirm;
  final String Function(int) formatMinutes;

  const _EstimateRow({
    required this.estimatedMinutes,
    required this.showCustom,
    required this.customController,
    required this.onSelect,
    required this.onClear,
    required this.onShowCustom,
    required this.onCustomConfirm,
    required this.formatMinutes,
  });

  static const _presets = [15, 30, 60, 120];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          Icons.timer_outlined,
          size: AppIconSize.md,
          color: colorScheme.onSurfaceVariant,
        ),
        AppSpacing.hSm,
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Preset chips
                ..._presets.map((mins) {
                  final selected = estimatedMinutes == mins;
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(formatMinutes(mins)),
                      selected: selected,
                      onSelected: (_) => selected ? onClear() : onSelect(mins),
                    ),
                  );
                }),
                // Custom chip
                if (!showCustom)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.xs),
                    child: ChoiceChip(
                      label: Text(
                        estimatedMinutes != null &&
                                !_presets.contains(estimatedMinutes)
                            ? formatMinutes(estimatedMinutes!)
                            : 'Custom',
                      ),
                      selected: estimatedMinutes != null &&
                          !_presets.contains(estimatedMinutes),
                      onSelected: (_) {
                        if (estimatedMinutes != null &&
                            !_presets.contains(estimatedMinutes)) {
                          onClear();
                        } else {
                          onShowCustom();
                        }
                      },
                    ),
                  ),
                // Custom input field
                if (showCustom)
                  SizedBox(
                    width: 100,
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: customController,
                            autofocus: true,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              hintText: 'min',
                              isDense: true,
                              suffixText: 'min',
                            ),
                            onSubmitted: (_) => onCustomConfirm(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.check_rounded, size: 18),
                          onPressed: onCustomConfirm,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                // Clear button when value set
                if (estimatedMinutes != null && !showCustom)
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    onPressed: onClear,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Category Row
// ─────────────────────────────────────────────────────────────────────────────

class _CategoryRow extends StatelessWidget {
  final List<CategoryEntity> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;
  final VoidCallback onAddNew;

  const _CategoryRow({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
    required this.onAddNew,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final noneSelected = selectedId == null;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // None chip
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.sm),
            child: FilterChip(
              label: const Text('None'),
              selected: noneSelected,
              avatar: noneSelected
                  ? const Icon(Icons.check_rounded, size: 14)
                  : null,
              onSelected: (_) => onSelect(null),
            ),
          ),

          // Category chips
          ...categories.map((cat) {
            final isSelected = selectedId == cat.id;
            final color = cat.color;
            return Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: FilterChip(
                label: Text(
                  cat.name,
                  style: TextStyle(
                    color: isSelected ? color : color.withValues(alpha: 0.85),
                    fontWeight: isSelected
                        ? FontWeight.w600
                        : FontWeight.normal,
                  ),
                ),
                selected: isSelected,
                avatar: isSelected
                    ? Icon(Icons.check_rounded, size: 14, color: color)
                    : Icon(cat.icon, size: 14, color: color.withValues(alpha: 0.7)),
                backgroundColor: color.withValues(alpha: 0.08),
                selectedColor: color.withValues(alpha: 0.18),
                checkmarkColor: color,
                showCheckmark: false,
                onSelected: (_) => onSelect(isSelected ? null : cat.id),
              ),
            );
          }),

          // Add new chip
          ActionChip(
            avatar: const Icon(Icons.add_rounded, size: 16),
            label: const Text('New'),
            onPressed: onAddNew,
            backgroundColor: colorScheme.surfaceContainerHighest,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Attachments Section (UI only)
// ─────────────────────────────────────────────────────────────────────────────

class _AttachmentsSection extends StatefulWidget {
  const _AttachmentsSection();

  @override
  State<_AttachmentsSection> createState() => _AttachmentsSectionState();
}

class _AttachmentsSectionState extends State<_AttachmentsSection> {
  // Placeholder list — actual file picking will be wired later.
  final List<_AttachmentPlaceholder> _attachments = [];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_attachments.isNotEmpty) ...[
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _attachments.asMap().entries.map((e) {
              final i = e.key;
              final a = e.value;
              return Chip(
                avatar: Icon(a.icon, size: 16),
                label: Text(
                  a.name,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                onDeleted: () => setState(() => _attachments.removeAt(i)),
              );
            }).toList(),
          ),
          AppSpacing.vSm,
        ],
        OutlinedButton.icon(
          onPressed: () {
            // File picking will be implemented later.
            // For now, add a placeholder to demonstrate the UI.
            setState(() {
              _attachments.add(
                _AttachmentPlaceholder(
                  name: 'file_${_attachments.length + 1}.pdf',
                  icon: Icons.attach_file_rounded,
                ),
              );
            });
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('File picker coming soon'),
                duration: Duration(seconds: 1),
              ),
            );
          },
          icon: const Icon(Icons.attach_file_rounded, size: 18),
          label: Text(
            _attachments.isEmpty ? 'Add attachment' : 'Add more',
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AttachmentPlaceholder {
  final String name;
  final IconData icon;
  const _AttachmentPlaceholder({required this.name, required this.icon});
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: context.text.titleMedium?.copyWith(
          color: context.colors.onSurface.withValues(alpha: 0.75),
        ),
      );
}

class _ChoiceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool valueIsHint;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _ChoiceTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.valueIsHint = false,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(
        value,
        style: valueIsHint
            ? TextStyle(
                color: Theme.of(context)
                    .colorScheme
                    .error
                    .withValues(alpha: 0.75),
              )
            : null,
      ),
      trailing: onClear != null
          ? IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 18),
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

class _RecurrenceSheet extends StatelessWidget {
  final RecurrenceType current;
  const _RecurrenceSheet({required this.current});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: RecurrenceType.values.map((r) {
            return ListTile(
              title: Text(r.label),
              trailing:
                  r == current ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.pop(context, r),
            );
          }).toList(),
        ),
      ),
    );
  }
}
