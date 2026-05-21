import 'package:flutter/services.dart';

class RingtoneInfo {
  final String title;
  final String uri;
  const RingtoneInfo({required this.title, required this.uri});
}

/// Type constants mirroring Android's RingtoneManager.
class RingtoneType {
  static const int ringtone = 1;
  static const int notification = 2;
  static const int alarm = 4;
  static const int all = 7;
}

/// Thin Dart wrapper around the com.premium.todo/ringtone MethodChannel.
class RingtoneService {
  RingtoneService._();
  static final RingtoneService instance = RingtoneService._();

  static const _channel = MethodChannel('com.premium.todo/ringtone');

  /// Returns all system ringtones of [type] (default: TYPE_RINGTONE).
  Future<List<RingtoneInfo>> getRingtones({
    int type = RingtoneType.ringtone,
  }) async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>(
        'getRingtones',
        {'type': type},
      );
      if (raw == null) return [];
      return raw.map((item) {
        final m = Map<String, String>.from(item as Map);
        return RingtoneInfo(title: m['title'] ?? '', uri: m['uri'] ?? '');
      }).toList();
    } on PlatformException catch (_) {
      return [];
    }
  }

  /// Plays the ringtone at [uri]. Stops any currently playing ringtone first.
  /// Throws [PlatformException] if native playback fails.
  Future<void> play(String uri, {bool looping = false}) async {
    await _channel.invokeMethod<void>('play', {
      'uri': uri,
      'looping': looping,
    });
  }

  /// Stops the currently playing ringtone. Silently ignores errors.
  Future<void> stop() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } on PlatformException catch (_) {}
  }

  /// Keeps the device screen on while alarm is active. Silently ignores errors.
  Future<void> keepScreenOn(bool keep) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', {'keep': keep});
    } on PlatformException catch (_) {}
  }

  /// Returns false on Android 14+ if the USE_FULL_SCREEN_INTENT permission
  /// has not been granted by the user. Always true on older OS versions.
  Future<bool> canUseFullScreenIntent() async {
    try {
      return await _channel.invokeMethod<bool>('canUseFullScreenIntent') ?? true;
    } on PlatformException catch (_) {
      return true;
    }
  }
}
