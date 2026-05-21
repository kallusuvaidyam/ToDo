import 'dart:io';

import 'package:badges/badges.dart' as badges;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/achievements/presentation/providers/achievement_provider.dart';

/// The main navigation shell that wraps all primary tabs with a
/// Material 3 [NavigationBar].  Injected by a GoRouter [ShellRoute] — the
/// [child] argument is the currently active tab screen.
class AppShell extends ConsumerStatefulWidget {
  final Widget child;

  const AppShell({super.key, required this.child});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  // ── Tab definitions ───────────────────────────────────────────────────────

  static const List<_TabDef> _tabs = [
    _TabDef(
      path: '/home',
      label: 'Tasks',
      icon: Icons.check_circle_outline_rounded,
      activeIcon: Icons.check_circle_rounded,
    ),
    _TabDef(
      path: '/planner',
      label: 'Planner',
      icon: Icons.calendar_month_outlined,
      activeIcon: Icons.calendar_month_rounded,
    ),
    _TabDef(
      path: '/focus',
      label: 'Focus',
      icon: Icons.timer_outlined,
      activeIcon: Icons.timer_rounded,
    ),
    _TabDef(
      path: '/stats',
      label: 'Stats',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
    ),
    _TabDef(
      path: '/profile',
      label: 'Profile',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  // ── Current index from route ──────────────────────────────────────────────

  int _currentIndex(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    for (int i = 0; i < _tabs.length; i++) {
      if (location.startsWith(_tabs[i].path)) return i;
    }
    return 0;
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final streak = ref.watch(currentStreakProvider);
    final currentIndex = _currentIndex(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Exit app?'),
            content: const Text('Are you sure you want to close the app?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Exit'),
              ),
            ],
          ),
        );
        if (shouldExit == true) exit(0);
      },
      child: Scaffold(
        body: widget.child,
        bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (index) {
          if (index == currentIndex) return;
          context.go(_tabs[index].path);
        },
        destinations: List.generate(_tabs.length, (index) {
          final tab = _tabs[index];
          final isActive = index == currentIndex;
          final baseIcon = Icon(isActive ? tab.activeIcon : tab.icon);

          // Stats tab (index 3) shows a streak badge when streak > 0.
          final iconWidget = (index == 3 && streak > 0)
              ? badges.Badge(
                  badgeContent: Text(
                    '$streak',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  badgeStyle: badges.BadgeStyle(
                    badgeColor: Colors.orange.shade700,
                    padding: const EdgeInsets.all(4),
                  ),
                  child: baseIcon,
                )
              : baseIcon;

          return NavigationDestination(
            icon: (index == 3 && streak > 0 && !isActive)
                ? badges.Badge(
                    badgeContent: Text(
                      '$streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    badgeStyle: badges.BadgeStyle(
                      badgeColor: Colors.orange.shade700,
                      padding: const EdgeInsets.all(4),
                    ),
                    child: Icon(tab.icon),
                  )
                : Icon(tab.icon),
            selectedIcon: iconWidget,
            label: tab.label,
          );
        }),
      ),
      ),
    );
  }
}

// ── Private data class ────────────────────────────────────────────────────────

class _TabDef {
  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _TabDef({
    required this.path,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
