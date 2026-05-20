import 'package:shared_preferences/shared_preferences.dart';

enum VibrationPattern {
  none('None', []),
  short('Short', [0, 300, 200, 300, 200, 300]),
  medium('Medium', [0, 500, 300, 500, 300, 500]),
  long('Long', [0, 1000, 500, 1000, 500, 1000]),
  urgent('Urgent', [0, 200, 100, 200, 100, 200, 100, 200, 100, 800]);

  final String label;
  final List<int> pattern;
  const VibrationPattern(this.label, this.pattern);
}

enum AlarmSoundType {
  defaultRingtone('Default Alarm'),
  systemRingtone('System Ringtone'),
  customFile('Custom MP3');

  final String label;
  const AlarmSoundType(this.label);
}

class AlarmPreferencesService {
  static const _soundTypeKey = 'alarm_sound_type';
  static const _customFilePathKey = 'alarm_custom_file_path';
  static const _customFileNameKey = 'alarm_custom_file_name';
  static const _systemRingtoneUriKey = 'alarm_system_ringtone_uri';
  static const _systemRingtoneTitleKey = 'alarm_system_ringtone_title';
  static const _vibrationPatternKey = 'alarm_vibration_pattern';
  static const _pendingAlarmKey = 'alarm_pending_task_id';
  static const _pendingAlarmTitleKey = 'alarm_pending_task_title';

  final SharedPreferences _prefs;
  AlarmPreferencesService(this._prefs);

  AlarmSoundType get soundType {
    final value = _prefs.getString(_soundTypeKey);
    return AlarmSoundType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => AlarmSoundType.defaultRingtone,
    );
  }

  Future<void> setSoundType(AlarmSoundType type) =>
      _prefs.setString(_soundTypeKey, type.name);

  String? get customFilePath => _prefs.getString(_customFilePathKey);
  String? get customFileName => _prefs.getString(_customFileNameKey);

  Future<void> setCustomFile(String path, String name) async {
    await _prefs.setString(_customFilePathKey, path);
    await _prefs.setString(_customFileNameKey, name);
  }

  String? get systemRingtoneUri => _prefs.getString(_systemRingtoneUriKey);
  String? get systemRingtoneTitle => _prefs.getString(_systemRingtoneTitleKey);

  Future<void> setSystemRingtone(String uri, String title) async {
    await _prefs.setString(_systemRingtoneUriKey, uri);
    await _prefs.setString(_systemRingtoneTitleKey, title);
  }

  VibrationPattern get vibrationPattern {
    final value = _prefs.getString(_vibrationPatternKey);
    return VibrationPattern.values.firstWhere(
      (e) => e.name == value,
      orElse: () => VibrationPattern.medium,
    );
  }

  Future<void> setVibrationPattern(VibrationPattern pattern) =>
      _prefs.setString(_vibrationPatternKey, pattern.name);

  // Pending alarm (for app-killed / background scenario)
  String? get pendingAlarmTaskId => _prefs.getString(_pendingAlarmKey);
  String? get pendingAlarmTitle => _prefs.getString(_pendingAlarmTitleKey);

  Future<void> setPendingAlarm(String taskId, String title) async {
    await _prefs.setString(_pendingAlarmKey, taskId);
    await _prefs.setString(_pendingAlarmTitleKey, title);
  }

  Future<void> clearPendingAlarm() async {
    await _prefs.remove(_pendingAlarmKey);
    await _prefs.remove(_pendingAlarmTitleKey);
  }
}
