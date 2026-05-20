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

class _PremiumTodoAppState extends ConsumerState<PremiumTodoApp> {
  bool _seededCategories = false;
  bool _purgedTrash = false;

  @override
  void initState() {
    super.initState();
    alarmNavigationNotifier.addListener(_onAlarmNavigation);
    // ValueNotifier doesn't replay current value to new listeners.
    // If main.dart set the value before runApp (kill-state alarm), handle it now.
    if (alarmNavigationNotifier.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _onAlarmNavigation());
    }
  }

  @override
  void dispose() {
    alarmNavigationNotifier.removeListener(_onAlarmNavigation);
    super.dispose();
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
