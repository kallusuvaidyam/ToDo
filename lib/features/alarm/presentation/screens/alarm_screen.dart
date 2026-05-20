import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:vibration/vibration.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/services/alarm_service.dart';
import '../../../../core/services/ringtone_service.dart';
import '../providers/alarm_providers.dart';

class AlarmScreen extends ConsumerStatefulWidget {
  /// JSON-encoded payload: {"taskId": "...", "title": "..."}
  final String payload;

  const AlarmScreen({super.key, required this.payload});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen>
    with WidgetsBindingObserver {
  late final String _taskId;
  late final String _taskTitle;

  final _ringtonePlayer = FlutterRingtonePlayer();
  AudioPlayer? _audioPlayer;
  Timer? _clockTicker;
  DateTime _now = DateTime.now();
  bool _dismissed = false;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    RingtoneService.instance.keepScreenOn(true);
    WidgetsBinding.instance.addObserver(this);

    final decoded = jsonDecode(widget.payload) as Map<String, dynamic>;
    _taskId = decoded['taskId'] as String? ?? '';
    _taskTitle = decoded['title'] as String? ?? 'Task Alarm';

    _startAlarm();
    _clockTicker = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) setState(() => _now = DateTime.now());
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTicker?.cancel();
    _stopAlarmAudio();
    RingtoneService.instance.keepScreenOn(false);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _startAlarm() async {
    final prefs = ref.read(alarmPreferencesProvider);

    // Vibration
    final pattern = prefs.vibrationPattern;
    if (pattern != VibrationPattern.none) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          unawaited(Vibration.vibrate(pattern: pattern.pattern, repeat: 0));
        }
      } catch (_) {}
    }

    // Audio: user-selected system ringtone
    if (prefs.soundType == AlarmSoundType.systemRingtone &&
        prefs.systemRingtoneUri != null) {
      try {
        await RingtoneService.instance.play(prefs.systemRingtoneUri!, looping: true);
        return;
      } catch (_) {} // fall through to default
    }

    // Audio: custom MP3
    if (prefs.soundType == AlarmSoundType.customFile &&
        prefs.customFilePath != null) {
      final file = File(prefs.customFilePath!);
      if (file.existsSync()) {
        try {
          _audioPlayer = AudioPlayer();
          await _audioPlayer!.setFilePath(prefs.customFilePath!);
          await _audioPlayer!.setLoopMode(LoopMode.one);
          await _audioPlayer!.play();
          return;
        } catch (_) {
          // Fall through to default ringtone
        }
      }
    }

    // Default: system alarm ringtone
    try {
      await _ringtonePlayer.playAlarm(looping: true, asAlarm: true);
    } catch (_) {}
  }

  Future<void> _stopAlarmAudio() async {
    unawaited(Vibration.cancel());
    await _audioPlayer?.stop();
    await _audioPlayer?.dispose();
    _audioPlayer = null;
    await _ringtonePlayer.stop();
    await RingtoneService.instance.stop();
  }

  Future<void> _dismiss() async {
    if (_dismissed) return;
    _dismissed = true;
    await _stopAlarmAudio();
    await ref.read(alarmPreferencesProvider).clearPendingAlarm();
    if (mounted) context.go('/home');
  }

  Future<void> _snooze(int minutes) async {
    if (_dismissed) return;
    _dismissed = true;
    await _stopAlarmAudio();
    await ref.read(alarmPreferencesProvider).clearPendingAlarm();
    unawaited(
      AlarmService.instance.snoozeAlarm(
        taskId: _taskId,
        taskTitle: _taskTitle,
        minutes: minutes,
      ),
    );
    if (mounted) context.go('/home');
  }

  void _showSnoozeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.grey[900],
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xxl)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.lg,
              ),
              child: Text(
                'Snooze for…',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            for (final minutes in [5, 10, 15, 30])
              ListTile(
                leading: Icon(Icons.snooze_rounded, color: Colors.orange[300]),
                title: Text(
                  '$minutes minutes',
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _snooze(minutes);
                },
              ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  String _pad(int v) => v.toString().padLeft(2, '0');

  String get _timeStr =>
      '${_pad(_now.hour)}:${_pad(_now.minute)}:${_pad(_now.second)}';

  String get _dateStr {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = days[(_now.weekday - 1).clamp(0, 6)];
    final month = months[(_now.month - 1).clamp(0, 11)];
    return '$day, ${_now.day} $month ${_now.year}';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xxl,
              vertical: AppSpacing.xxxl,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // ── Clock ──────────────────────────────────────────────────
                Column(
                  children: [
                    Text(
                      _timeStr,
                      style: const TextStyle(
                        fontSize: 64,
                        fontWeight: FontWeight.w200,
                        color: Colors.white,
                        letterSpacing: 4,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      _dateStr,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white.withValues(alpha: 0.55),
                        fontWeight: FontWeight.w300,
                      ),
                    ),
                  ],
                ),

                // ── Task info ──────────────────────────────────────────────
                Column(
                  children: [
                    // Pulsing alarm icon
                    _PulsingAlarmIcon(),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'ALARM',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange[300],
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _taskTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        height: 1.25,
                      ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),

                // ── Action buttons ─────────────────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _showSnoozeSheet,
                        icon: const Icon(
                          Icons.snooze_rounded,
                          color: Colors.white70,
                        ),
                        label: const Text(
                          'Snooze',
                          style: TextStyle(color: Colors.white70),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white30),
                          minimumSize: const Size.fromHeight(56),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _dismiss,
                        icon: const Icon(Icons.alarm_off_rounded),
                        label: const Text('Dismiss'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.orange[700],
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(56),
                          shape: const StadiumBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pulsing alarm icon animation
// ---------------------------------------------------------------------------

class _PulsingAlarmIcon extends StatefulWidget {
  @override
  State<_PulsingAlarmIcon> createState() => _PulsingAlarmIconState();
}

class _PulsingAlarmIconState extends State<_PulsingAlarmIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.9, end: 1.15).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(
        Icons.alarm_rounded,
        size: 80,
        color: Colors.orange[300],
      ),
    );
  }
}
