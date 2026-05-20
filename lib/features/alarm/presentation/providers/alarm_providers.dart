import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/services/alarm_service.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

final alarmPreferencesProvider = Provider<AlarmPreferencesService>((ref) {
  final prefs = ref.watch(sharedPrefsProvider);
  return AlarmPreferencesService(prefs);
});

final alarmServiceProvider = Provider<AlarmService>((_) => AlarmService.instance);

// --------------------------------------------------------------------------
// Sound type state
// --------------------------------------------------------------------------

final alarmSoundTypeProvider =
    NotifierProvider<_AlarmSoundNotifier, AlarmSoundType>(
  _AlarmSoundNotifier.new,
);

class _AlarmSoundNotifier extends Notifier<AlarmSoundType> {
  @override
  AlarmSoundType build() => ref.watch(alarmPreferencesProvider).soundType;

  Future<void> set(AlarmSoundType type) async {
    await ref.read(alarmPreferencesProvider).setSoundType(type);
    state = type;
  }
}

// --------------------------------------------------------------------------
// Vibration pattern state
// --------------------------------------------------------------------------

final alarmVibrationPatternProvider =
    NotifierProvider<_VibrationNotifier, VibrationPattern>(
  _VibrationNotifier.new,
);

class _VibrationNotifier extends Notifier<VibrationPattern> {
  @override
  VibrationPattern build() =>
      ref.watch(alarmPreferencesProvider).vibrationPattern;

  Future<void> set(VibrationPattern pattern) async {
    await ref.read(alarmPreferencesProvider).setVibrationPattern(pattern);
    state = pattern;
  }
}
