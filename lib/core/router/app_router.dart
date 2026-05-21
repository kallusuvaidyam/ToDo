import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/achievements/presentation/screens/achievements_screen.dart';
import '../../features/alarm/presentation/screens/alarm_screen.dart';
import '../../features/alarm/presentation/screens/alarm_settings_screen.dart';
import '../../features/alarm/presentation/screens/ringtone_picker_screen.dart';
import '../../features/analytics/presentation/screens/stats_screen.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/signup_screen.dart';
import '../../features/focus/presentation/screens/focus_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/onboarding/presentation/screens/splash_screen.dart';
import '../../features/planner/presentation/screens/planner_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/settings/presentation/providers/settings_provider.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/todo/presentation/screens/archived_tasks_screen.dart';
import '../../features/todo/presentation/screens/home_screen.dart';
import '../../features/todo/presentation/screens/task_editor_screen.dart';
import '../../features/todo/presentation/screens/trash_screen.dart';
// import '../../features/todo/presentation/screens/trash_screen.dart';
import '../../shared/widgets/app_shell.dart';

class AppRoutes {
  AppRoutes._();

  // Shell tabs (main nav)
  static const home = '/home';
  static const planner = '/planner';
  static const focus = '/focus';
  static const stats = '/stats';
  static const profile = '/profile';

  // Sub-routes (pushed on top of shell)
  static const splash = '/splash';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const signup = '/signup';
  static const task = '/task';
  static const settings = '/settings';
  static const archived = '/archived';
  static const trash = '/trash';
  static const policy = '/policy';
  static const achievements = '/achievements';
  static const alarm = '/alarm';
  static const alarmSettings = '/alarm-settings';
  static const ringtonePicker = '/ringtone-picker';

  // Legacy alias kept for backward-compat internal links
  static const calendar = '/planner';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final onboardingDone = ref.read(onboardingProvider);
      final loc = state.matchedLocation;

      // While auth is loading, stay on splash.
      if (authState.isLoading && loc != AppRoutes.splash) {
        return AppRoutes.splash;
      }

      final user = authState.value;
      final isLoggedIn = user != null;

      final goingToAuth = loc == AppRoutes.login || loc == AppRoutes.signup;
      final atSplash = loc == AppRoutes.splash;
      final atOnboarding = loc == AppRoutes.onboarding;

      // Force onboarding if not done.
      if (!onboardingDone && !isLoggedIn && !atOnboarding && !atSplash) {
        return AppRoutes.onboarding;
      }

      // If logged in and on an auth/splash/onboarding page → go home.
      if (isLoggedIn && (atSplash || goingToAuth || atOnboarding)) {
        return AppRoutes.home;
      }

      // If not logged in and at splash (after loading) → login or onboarding.
      if (!isLoggedIn && atSplash && !authState.isLoading) {
        return onboardingDone ? AppRoutes.login : AppRoutes.onboarding;
      }

      // Alarm screen is accessible without login (fires from lock screen).
      if (loc.startsWith(AppRoutes.alarm)) return null;

      // Protect shell + sub-routes.
      const protected = {
        AppRoutes.home,
        AppRoutes.planner,
        AppRoutes.focus,
        AppRoutes.stats,
        AppRoutes.profile,
        AppRoutes.settings,
        AppRoutes.trash,
        AppRoutes.archived,
        AppRoutes.achievements,
      };
      if (!isLoggedIn && (protected.contains(loc) || loc.startsWith('/task'))) {
        return AppRoutes.login;
      }

      return null;
    },
    routes: [
      // ── Unauthenticated routes ─────────────────────────────────────────
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignupScreen(),
      ),

      // ── Main shell (bottom navigation) ────────────────────────────────
      ShellRoute(
        builder: (context, state, child) => AppShell(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.planner,
            builder: (context, state) => const PlannerScreen(),
          ),
          GoRoute(
            path: AppRoutes.focus,
            builder: (context, state) => const FocusScreen(),
          ),
          GoRoute(
            path: AppRoutes.stats,
            builder: (context, state) => const StatsScreen(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      // ── Pushed on top of shell (no bottom nav) ─────────────────────────
      GoRoute(
        path: '${AppRoutes.task}/:id',
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? 'new';
          return TaskEditorScreen(taskId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.trash,
        builder: (context, state) => const TrashScreen(),
      ),
      GoRoute(
        path: AppRoutes.archived,
        builder: (context, state) => const ArchivedTasksScreen(),
      ),
      GoRoute(
        path: AppRoutes.achievements,
        builder: (context, state) => const AchievementsScreen(),
      ),

      // ── Alarm routes (not auth-protected — must work from lock screen) ──
      GoRoute(
        path: '${AppRoutes.alarm}/:payload',
        builder: (context, state) {
          final payload = state.pathParameters['payload'] ?? '{}';
          return AlarmScreen(payload: payload);
        },
      ),
      GoRoute(
        path: AppRoutes.alarmSettings,
        builder: (context, state) => const AlarmSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.ringtonePicker,
        builder: (context, state) => const RingtonePickerScreen(),
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64),
              const SizedBox(height: 16),
              Text(
                'Page not found',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                state.uri.toString(),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go(AppRoutes.home),
                child: const Text('Go home'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
});

/// Bridges Riverpod auth/onboarding state with GoRouter's refreshListenable.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(this._ref) {
    _authSub = _ref.listen<dynamic>(authStateProvider, (_, __) {
      notifyListeners();
    });
    _onboardingSub = _ref.listen<bool>(onboardingProvider, (_, __) {
      notifyListeners();
    });
  }

  final Ref _ref;
  late final ProviderSubscription<dynamic> _authSub;
  late final ProviderSubscription<bool> _onboardingSub;

  @override
  void dispose() {
    _authSub.close();
    _onboardingSub.close();
    super.dispose();
  }
}
