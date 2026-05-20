import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../domain/entities/task_priority.dart';
import '../providers/todo_provider.dart';

// ---------------------------------------------------------------------------
// Data models
// ---------------------------------------------------------------------------

class DateRange extends Equatable {
  final DateTime from;
  final DateTime to;

  const DateRange({required this.from, required this.to});

  @override
  List<Object?> get props => [from, to];
}

class AdvancedFilter extends Equatable {
  final Set<TaskPriority> priorities;
  final Set<String> categoryIds;
  final DateRange? dateRange;
  final bool? hasReminder;
  final bool? isRecurring;

  const AdvancedFilter({
    this.priorities = const {},
    this.categoryIds = const {},
    this.dateRange,
    this.hasReminder,
    this.isRecurring,
  });

  /// Returns true if any filter criterion is actively set.
  bool get isActive =>
      priorities.isNotEmpty ||
      categoryIds.isNotEmpty ||
      dateRange != null ||
      hasReminder != null ||
      isRecurring != null;

  AdvancedFilter copyWith({
    Set<TaskPriority>? priorities,
    Set<String>? categoryIds,
    DateRange? dateRange,
    bool? hasReminder,
    bool? isRecurring,
    bool clearDateRange = false,
    bool clearHasReminder = false,
    bool clearIsRecurring = false,
  }) {
    return AdvancedFilter(
      priorities: priorities ?? this.priorities,
      categoryIds: categoryIds ?? this.categoryIds,
      dateRange: clearDateRange ? null : (dateRange ?? this.dateRange),
      hasReminder:
          clearHasReminder ? null : (hasReminder ?? this.hasReminder),
      isRecurring:
          clearIsRecurring ? null : (isRecurring ?? this.isRecurring),
    );
  }

  @override
  List<Object?> get props => [
        priorities,
        categoryIds,
        dateRange,
        hasReminder,
        isRecurring,
      ];
}

// ---------------------------------------------------------------------------
// Provider
// ---------------------------------------------------------------------------

final advancedFilterProvider =
    NotifierProvider<AdvancedFilterNotifier, AdvancedFilter>(
  AdvancedFilterNotifier.new,
);

class AdvancedFilterNotifier extends Notifier<AdvancedFilter> {
  @override
  AdvancedFilter build() => const AdvancedFilter();

  void togglePriority(TaskPriority p) {
    final current = Set<TaskPriority>.from(state.priorities);
    if (current.contains(p)) {
      current.remove(p);
    } else {
      current.add(p);
    }
    state = state.copyWith(priorities: current);
  }

  void toggleCategory(String catId) {
    final current = Set<String>.from(state.categoryIds);
    if (current.contains(catId)) {
      current.remove(catId);
    } else {
      current.add(catId);
    }
    state = state.copyWith(categoryIds: current);
  }

  void setDateRange(DateRange? range) {
    if (range == null) {
      state = state.copyWith(clearDateRange: true);
    } else {
      state = state.copyWith(dateRange: range);
    }
  }

  void setHasReminder(bool? v) {
    if (v == null) {
      state = state.copyWith(clearHasReminder: true);
    } else {
      state = state.copyWith(hasReminder: v);
    }
  }

  void setIsRecurring(bool? v) {
    if (v == null) {
      state = state.copyWith(clearIsRecurring: true);
    } else {
      state = state.copyWith(isRecurring: v);
    }
  }

  void setPriority(TaskPriority? p) {
    state = state.copyWith(
      priorities: p != null ? {p} : const <TaskPriority>{},
    );
  }

  void clear() => state = const AdvancedFilter();
}

/// Chains the [AdvancedFilter] on top of [filteredTodosProvider].
final advancedFilteredTodosProvider =
    Provider<AsyncValue<List<dynamic>>>((ref) {
  final base = ref.watch(filteredTodosProvider);
  final advFilter = ref.watch(advancedFilterProvider);

  if (!advFilter.isActive) return base;

  return base.whenData((list) {
    Iterable<dynamic> result = list;

    if (advFilter.priorities.isNotEmpty) {
      result = result
          .where((t) => advFilter.priorities.contains(t.priority));
    }

    if (advFilter.categoryIds.isNotEmpty) {
      result = result.where(
        (t) =>
            t.categoryId != null &&
            advFilter.categoryIds.contains(t.categoryId as String),
      );
    }

    if (advFilter.dateRange != null) {
      final from = DateTime(
        advFilter.dateRange!.from.year,
        advFilter.dateRange!.from.month,
        advFilter.dateRange!.from.day,
      );
      final to = DateTime(
        advFilter.dateRange!.to.year,
        advFilter.dateRange!.to.month,
        advFilter.dateRange!.to.day,
        23,
        59,
        59,
      );
      result = result.where(
        (t) =>
            t.dueDate != null &&
            !(t.dueDate as DateTime).isBefore(from) &&
            !(t.dueDate as DateTime).isAfter(to),
      );
    }

    if (advFilter.hasReminder != null) {
      result = result.where(
        (t) =>
            advFilter.hasReminder!
                ? t.reminderTime != null
                : t.reminderTime == null,
      );
    }

    if (advFilter.isRecurring != null) {
      result = result.where(
        (t) =>
            advFilter.isRecurring!
                ? t.recurrence != RecurrenceType.none
                : t.recurrence == RecurrenceType.none,
      );
    }

    return result.toList();
  });
});

// ---------------------------------------------------------------------------
// Widget
// ---------------------------------------------------------------------------

/// Shows the AdvancedFilterSheet as a modal bottom sheet.
void showAdvancedFilterSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.xxl),
      ),
    ),
    builder: (_) => const AdvancedFilterSheet(),
  );
}

class AdvancedFilterSheet extends ConsumerWidget {
  const AdvancedFilterSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(advancedFilterProvider);
    final notifier = ref.read(advancedFilterProvider.notifier);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          mainAxisSize: MainAxisSize.max,
          children: [

            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: context.colors.onSurface.withValues(alpha: 0.2),
                  borderRadius: AppRadius.brPill,
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: [
                  Text(
                    'Filters',
                    style: context.text.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: filter.isActive ? notifier.clear : null,
                    child: const Text('Clear all'),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            // Scrollable body
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.huge,
                ),
                children: [
                  // ---- Priority + Date Range on same row --------------
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<TaskPriority?>(
                          initialValue: filter.priorities.isEmpty
                              ? null
                              : filter.priorities.first,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Priority',
                            prefixIcon:
                                Icon(Icons.flag_outlined, size: 18),
                            isDense: true,
                          ),
                          selectedItemBuilder: (_) => [
                            const Text(
                              'Any',
                              overflow: TextOverflow.ellipsis,
                            ),
                            ...TaskPriority.values.map(
                              (p) => Text(
                                p.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          items: [
                            const DropdownMenuItem<TaskPriority?>(
                              value: null,
                              child: Text('Any'),
                            ),
                            ...TaskPriority.values.map(
                              (p) => DropdownMenuItem<TaskPriority?>(
                                value: p,
                                child: Row(
                                  children: [
                                    Icon(
                                      p.icon,
                                      size: 14,
                                      color: p.color,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(p.label),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          onChanged: notifier.setPriority,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _DateRangeDropdownField(
                          current: filter.dateRange,
                          onSet: notifier.setDateRange,
                        ),
                      ),
                    ],
                  ),
                  AppSpacing.vXxl,
                  // ---- Options section --------------------------------
                  const _SectionLabel(label: 'Options'),
                  AppSpacing.vSm,
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _ToggleChip(
                        label: 'Has reminder',
                        icon: Icons.notifications_active_outlined,
                        value: filter.hasReminder,
                        onTap: () {
                          if (filter.hasReminder == true) {
                            notifier.setHasReminder(null);
                          } else {
                            notifier.setHasReminder(true);
                          }
                        },
                      ),
                      _ToggleChip(
                        label: 'Recurring only',
                        icon: Icons.repeat_rounded,
                        value: filter.isRecurring,
                        onTap: () {
                          if (filter.isRecurring == true) {
                            notifier.setIsRecurring(null);
                          } else {
                            notifier.setIsRecurring(true);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Section label
// ---------------------------------------------------------------------------

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: context.text.labelLarge?.copyWith(
        color: context.colors.onSurface.withValues(alpha: 0.55),
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Toggle chip
// ---------------------------------------------------------------------------

class _ToggleChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool? value;
  final VoidCallback onTap;

  const _ToggleChip({
    required this.label,
    required this.icon,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final active = value == true;
    return FilterChip(
      label: Text(label),
      avatar: Icon(
        icon,
        size: 16,
        color: active ? context.colors.onPrimary : context.colors.primary,
      ),
      selected: active,
      onSelected: (_) => onTap(),
      selectedColor: context.colors.primary,
      checkmarkColor: context.colors.onPrimary,
      labelStyle: TextStyle(
        color: active
            ? context.colors.onPrimary
            : context.colors.onSurface,
        fontWeight: active ? FontWeight.w600 : FontWeight.normal,
      ),
      side: BorderSide(
        color: active
            ? context.colors.primary
            : context.colors.outline.withValues(alpha: 0.5),
      ),
      showCheckmark: false,
    );
  }
}

// ---------------------------------------------------------------------------
// Date range dropdown field
// ---------------------------------------------------------------------------

class _DateRangeDropdownField extends StatefulWidget {
  final DateRange? current;
  final void Function(DateRange?) onSet;

  const _DateRangeDropdownField({
    required this.current,
    required this.onSet,
  });

  @override
  State<_DateRangeDropdownField> createState() =>
      _DateRangeDropdownFieldState();
}

class _DateRangeDropdownFieldState extends State<_DateRangeDropdownField> {
  static DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String? _keyFrom(DateRange? range) {
    if (range == null) return null;
    final t = _today;
    if (DateFormatter.isSameDay(range.from, t) &&
        DateFormatter.isSameDay(range.to, t)) {
      return 'today';
    }
    if (DateFormatter.isSameDay(range.from, t) &&
        DateFormatter.isSameDay(
          range.to,
          t.add(Duration(days: 6 - t.weekday % 7)),
        )) {
      return 'week';
    }
    if (DateFormatter.isSameDay(range.from, t) &&
        DateFormatter.isSameDay(
          range.to,
          DateTime(t.year, t.month + 1, 0),
        )) {
      return 'month';
    }
    return 'custom';
  }

  String _customLabel() {
    final c = widget.current;
    if (c == null) return 'Custom…';
    return '${c.from.day}/${c.from.month} – ${c.to.day}/${c.to.month}';
  }

  Future<void> _handleChange(String? key) async {
    final t = _today;
    switch (key) {
      case null:
        widget.onSet(null);
      case 'today':
        widget.onSet(DateRange(from: t, to: t));
      case 'week':
        widget.onSet(
          DateRange(
            from: t,
            to: t.add(Duration(days: 6 - t.weekday % 7)),
          ),
        );
      case 'month':
        widget.onSet(
          DateRange(
            from: t,
            to: DateTime(t.year, t.month + 1, 0),
          ),
        );
      case 'custom':
        if (!mounted) { return; }
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
          initialDateRange: widget.current != null
              ? DateTimeRange(
                  start: widget.current!.from,
                  end: widget.current!.to,
                )
              : null,
        );
        if (picked != null && mounted) {
          widget.onSet(DateRange(from: picked.start, to: picked.end));
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final key = _keyFrom(widget.current);
    return DropdownButtonFormField<String?>(
      initialValue: key,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Date Range',
        prefixIcon: Icon(Icons.date_range_outlined, size: 18),
        isDense: true,
      ),
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text('Any date'),
        ),
        const DropdownMenuItem<String?>(
          value: 'today',
          child: Text('Today'),
        ),
        const DropdownMenuItem<String?>(
          value: 'week',
          child: Text('This week'),
        ),
        const DropdownMenuItem<String?>(
          value: 'month',
          child: Text('This month'),
        ),
        DropdownMenuItem<String?>(
          value: 'custom',
          child: Text(_customLabel()),
        ),
      ],
      onChanged: _handleChange,
    );
  }
}
