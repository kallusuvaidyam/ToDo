import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPrefsProvider);
    final saved = prefs.getString(AppConstants.themeModeKey);
    return _fromString(saved);
  }

  Future<void> setMode(ThemeMode mode) async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setString(AppConstants.themeModeKey, mode.name);
    state = mode;
  }

  ThemeMode _fromString(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }
}

final themeModeProvider =
    NotifierProvider<ThemeModeNotifier, ThemeMode>(ThemeModeNotifier.new);

/// Onboarding completion
class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPrefsProvider);
    return prefs.getBool(AppConstants.onboardingCompletedKey) ?? false;
  }

  Future<void> complete() async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(AppConstants.onboardingCompletedKey, true);
    state = true;
  }
}

final onboardingProvider =
    NotifierProvider<OnboardingNotifier, bool>(OnboardingNotifier.new);

class TrashAutoDeleteDaysNotifier extends Notifier<int?> {
  @override
  int? build() {
    final prefs = ref.watch(sharedPrefsProvider);
    final saved = prefs.getInt(AppConstants.trashAutoDeleteDaysKey);
    if (saved == null || saved < 0) return null;
    return saved;
  }

  Future<void> setDays(int? days) async {
    final prefs = ref.read(sharedPrefsProvider);
    if (days == null) {
      await prefs.setInt(AppConstants.trashAutoDeleteDaysKey, -1);
    } else {
      await prefs.setInt(AppConstants.trashAutoDeleteDaysKey, days);
    }
    state = days;
  }
}

final trashAutoDeleteDaysProvider =
    NotifierProvider<TrashAutoDeleteDaysNotifier, int?>(
  TrashAutoDeleteDaysNotifier.new,
);
