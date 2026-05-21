import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// import 'package:flutter_gen/gen_l10n/app_localizations.dart';
// Uncomment after running: flutter pub get && flutter gen-l10n

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/services/alarm_service.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/presentation/providers/settings_provider.dart';
import 'features/todo/presentation/providers/todo_provider.dart';

class PremiumTodoApp extends ConsumerStatefulWidget {
  const PremiumTodoApp({super.key});

  @override
  ConsumerState<PremiumTodoApp> createState() => _PremiumTodoAppState();
}

class _PremiumTodoAppState extends ConsumerState<PremiumTodoApp>
    with WidgetsBindingObserver {
  bool _seededCategories = false;
  bool _purgedTrash = false;

  // Periodic check: fires alarm screen when a task is due while app is live.
  Timer? _alarmCheckTimer;
  // Track which task IDs we've already navigated to so we don't double-fire.
  final Set<String> _firedAlarmIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    alarmNavigationNotifier.addListener(_onAlarmNavigation);
    // ValueNotifier doesn't replay current value to new listeners.
    // If main.dart set the value before runApp (kill-state alarm), handle it now.
    if (alarmNavigationNotifier.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onAlarmNavigation());
    }
    _startAlarmCheck();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    alarmNavigationNotifier.removeListener(_onAlarmNavigation);
    _alarmCheckTimer?.cancel();
    super.dispose();
  }

  // ── Background-state alarm polling ────────────────────────────────────────

  void _startAlarmCheck() {
    _alarmCheckTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      _checkDueAlarms();
    });
  }

  void _checkDueAlarms() {
    final todos = ref.read(todosStreamProvider).valueOrNull;
    if (todos == null) return;
    final now = DateTime.now();
    for (final todo in todos) {
      if (todo.dueDate == null || todo.isCompleted) continue;
      if (_firedAlarmIds.contains(todo.id)) continue;
      final diffSec = todo.dueDate!.difference(now).inSeconds;
      // Fire if task is due within a 90-second window (handles timer drift).
      if (diffSec >= -10 && diffSec <= 90) {
        _firedAlarmIds.add(todo.id);
        alarmNavigationNotifier.value = {
          'taskId': todo.id,
          'title': todo.title,
        };
        break;
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // When the app is brought back from background (e.g. user taps notification),
    // immediately check for due alarms without waiting for the next timer tick.
    if (state == AppLifecycleState.resumed) {
      _checkDueAlarms();
    }
  }

  void _onAlarmNavigation() {
    final data = alarmNavigationNotifier.value;
    if (data == null) return;
    alarmNavigationNotifier.value = null;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final payload = jsonEncode(data);
      ref.read(appRouterProvider).push('/alarm/$payload');
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_seededCategories) {
      _seededCategories = true;
      // WidgetsBinding.instance.addPostFrameCallback((_) {
      //   ref
      //       .read(categoryControllerProvider.notifier)
      //       .seedDefaultCategoriesIfEmpty();
      // });
    }
    if (!_purgedTrash) {
      _purgedTrash = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final retentionDays = ref.read(trashAutoDeleteDaysProvider);
        ref
            .read(todoControllerProvider.notifier)
            .purgeExpiredTrash(retentionDays);
      });
    }

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: router,

      // ── Localization ──────────────────────────────────────────────────────
      localizationsDelegates: const [
        // AppLocalizations.delegate,          // re-enable after flutter gen-l10n
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'),
        // Room for: Locale('es'), Locale('fr'), Locale('de'), Locale('ar')
      ],

      builder: (context, child) {
        // Lock text scale to a sane range so layouts never blow up
        final mq = MediaQuery.of(context);
        final clamped = mq.textScaler.clamp(
          minScaleFactor: 0.9,
          maxScaleFactor: 1.3,
        );
        return MediaQuery(
          data: mq.copyWith(textScaler: clamped),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
