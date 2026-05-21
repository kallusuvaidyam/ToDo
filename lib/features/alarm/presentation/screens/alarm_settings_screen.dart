import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_ringtone_player/flutter_ringtone_player.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:vibration/vibration.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/services/alarm_service.dart';
import '../../../../core/services/ringtone_service.dart';
import '../providers/alarm_providers.dart';

class AlarmSettingsScreen extends ConsumerStatefulWidget {
  const AlarmSettingsScreen({super.key});

  @override
  ConsumerState<AlarmSettingsScreen> createState() =>
      _AlarmSettingsScreenState();
}

class _AlarmSettingsScreenState extends ConsumerState<AlarmSettingsScreen>
    with WidgetsBindingObserver {
  final _ringtonePlayer = FlutterRingtonePlayer();
  AudioPlayer? _previewPlayer;
  bool _previewing = false;
  bool _batteryOptEnabled = false;
  bool _exactAlarmDenied = false;
  bool _fullScreenIntentDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkBatteryOptimization();
    _checkExactAlarmPermission();
    _checkFullScreenIntent();
  }

  Future<void> _checkBatteryOptimization() async {
    if (!Platform.isAndroid) return;
    final status = await Permission.ignoreBatteryOptimizations.status;
    if (mounted) setState(() => _batteryOptEnabled = !status.isGranted);
  }

  Future<void> _checkExactAlarmPermission() async {
    if (!Platform.isAndroid) return;
    final status = await Permission.scheduleExactAlarm.status;
    if (mounted) setState(() => _exactAlarmDenied = !status.isGranted);
  }

  Future<void> _checkFullScreenIntent() async {
    if (!Platform.isAndroid) return;
    final can = await RingtoneService.instance.canUseFullScreenIntent();
    if (mounted) setState(() => _fullScreenIntentDenied = !can);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkBatteryOptimization();
      _checkExactAlarmPermission();
      _checkFullScreenIntent();
    }
    if (state == AppLifecycleState.paused && _previewing) {
      _stopPreview();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopPreview();
    super.dispose();
  }

  Future<void> _pickCustomFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'wav', 'ogg', 'm4a', 'aac'],
      allowMultiple: false,
    );
    if (!mounted) return;
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;
    if (file.path == null) return;

    await ref
        .read(alarmPreferencesProvider)
        .setCustomFile(file.path!, file.name);
    await ref
        .read(alarmSoundTypeProvider.notifier)
        .set(AlarmSoundType.customFile);
    if (mounted) setState(() {});
  }

  Future<void> _stopPreview() async {
    _previewing = false;
    await _previewPlayer?.stop();
    await _previewPlayer?.dispose();
    _previewPlayer = null;
    await _ringtonePlayer.stop();
    await RingtoneService.instance.stop();
    unawaited(Vibration.cancel());
    if (mounted) setState(() {});
  }

  Future<void> _scheduleTestAlarm() async {
    final alarmTime = DateTime.now().add(const Duration(seconds: 10));
    await AlarmService.instance.scheduleAlarm(
      taskId: '__test_alarm__',
      taskTitle: 'Test Alarm',
      alarmTime: alarmTime,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Test alarm scheduled — fires in 10 seconds'),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _togglePreview() async {
    if (_previewing) {
      await _stopPreview();
      return;
    }
    setState(() => _previewing = true);

    final prefs = ref.read(alarmPreferencesProvider);

    // Vibration preview
    final vibPattern = prefs.vibrationPattern;
    if (vibPattern != VibrationPattern.none) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          unawaited(Vibration.vibrate(pattern: vibPattern.pattern, repeat: 0));
        }
      } catch (_) {}
    }

    // Audio preview: custom MP3
    if (prefs.soundType == AlarmSoundType.customFile &&
        prefs.customFilePath != null) {
      final file = File(prefs.customFilePath!);
      if (file.existsSync()) {
        try {
          _previewPlayer = AudioPlayer();
          await _previewPlayer!.setFilePath(prefs.customFilePath!);
          await _previewPlayer!.play();
        } catch (_) {
          await _stopPreview();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not play audio file')),
            );
          }
          return;
        }
        Future.delayed(const Duration(seconds: 5), () {
          if (_previewing) _stopPreview();
        });
        return;
      }
    }

    // Audio preview: system ringtone chosen by user
    if (prefs.soundType == AlarmSoundType.systemRingtone &&
        prefs.systemRingtoneUri != null) {
      try {
        await RingtoneService.instance.play(prefs.systemRingtoneUri!);
        Future.delayed(const Duration(seconds: 5), () {
          if (_previewing) _stopPreview();
        });
        return;
      } catch (_) {
        // fall through to default ringtone
      }
    }

    // Default: system alarm ringtone
    try {
      await _ringtonePlayer.playAlarm(looping: false, asAlarm: true);
      Future.delayed(const Duration(seconds: 5), () {
        if (_previewing) _stopPreview();
      });
    } catch (_) {
      setState(() => _previewing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Rebuild the app with "flutter run" to enable ringtone preview',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final soundType = ref.watch(alarmSoundTypeProvider);
    final vibPattern = ref.watch(alarmVibrationPatternProvider);
    final prefs = ref.watch(alarmPreferencesProvider);
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Alarm Settings')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: AppSpacing.huge),
        children: [
          // ── Full-screen intent warning (Android 14+) ─────────────────────
          if (_fullScreenIntentDenied)
            _FullScreenIntentWarningCard(
              onFix: () async {
                await openAppSettings();
                await _checkFullScreenIntent();
              },
            ),

          // ── Exact alarm permission warning ────────────────────────────────
          if (_exactAlarmDenied)
            _ExactAlarmWarningCard(
              onFix: () async {
                await Permission.scheduleExactAlarm.request();
                await _checkExactAlarmPermission();
              },
            ),

          // ── Battery optimization warning ──────────────────────────────────
          if (_batteryOptEnabled)
            _BatteryOptWarningCard(
              onFix: () async {
                await Permission.ignoreBatteryOptimizations.request();
                await _checkBatteryOptimization();
              },
            ),

          // ── Sound ────────────────────────────────────────────────────────
          const _SectionHeader('Sound'),

          // Default ringtone tile
          _SoundTile(
            icon: Icons.music_note_rounded,
            title: 'Default Ringtone',
            subtitle: "Uses your phone's default alarm sound",
            selected: soundType == AlarmSoundType.defaultRingtone,
            onTap: () => ref
                .read(alarmSoundTypeProvider.notifier)
                .set(AlarmSoundType.defaultRingtone),
          ),

          // System ringtone tile — opens full list picker
          _SoundTile(
            icon: Icons.library_music_rounded,
            title: 'System Ringtone',
            subtitle: prefs.soundType == AlarmSoundType.systemRingtone &&
                    prefs.systemRingtoneTitle != null
                ? prefs.systemRingtoneTitle!
                : 'Choose from your phone\'s ringtones',
            selected: soundType == AlarmSoundType.systemRingtone,
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(AppRoutes.ringtonePicker),
          ),

          // Custom MP3 tile
          _SoundTile(
            icon: Icons.audio_file_rounded,
            title: 'Custom MP3',
            subtitle: prefs.customFileName ?? 'No file selected — tap to browse',
            selected: soundType == AlarmSoundType.customFile,
            onTap: () {
              if (prefs.customFilePath != null) {
                ref
                    .read(alarmSoundTypeProvider.notifier)
                    .set(AlarmSoundType.customFile);
              } else {
                _pickCustomFile();
              }
            },
          ),

          if (soundType == AlarmSoundType.customFile)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.md,
              ),
              child: OutlinedButton.icon(
                onPressed: _pickCustomFile,
                icon: const Icon(Icons.folder_open_rounded),
                label: Text(
                  prefs.customFilePath == null
                      ? 'Browse device for MP3'
                      : 'Change file',
                ),
              ),
            ),

          const Divider(),

          // ── Vibration ────────────────────────────────────────────────────
          const _SectionHeader('Vibration Pattern'),

          ...VibrationPattern.values.map(
            (pattern) => _VibrationTile(
              pattern: pattern,
              selected: vibPattern == pattern,
              onTap: () =>
                  ref.read(alarmVibrationPatternProvider.notifier).set(pattern),
            ),
          ),

          const Divider(),

          // ── Preview ──────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Preview your alarm settings.',
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurface.withValues(alpha: 0.6),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: _togglePreview,
                  icon: Icon(
                    _previewing
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded,
                  ),
                  label: Text(_previewing ? 'Stop Preview' : 'Preview Alarm'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: _previewing ? cs.error : cs.primary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: _scheduleTestAlarm,
                  icon: const Icon(Icons.alarm_add_rounded),
                  label: const Text('Test Alarm (fires in 10 sec)'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reusable tile widgets (avoid deprecated RadioListTile API)
// ---------------------------------------------------------------------------

class _SoundTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SoundTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: selected ? cs.primary : null),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: trailing ??
          (selected
              ? Icon(Icons.radio_button_checked_rounded, color: cs.primary)
              : const Icon(Icons.radio_button_off_rounded)),
      onTap: onTap,
    );
  }
}

class _VibrationTile extends StatelessWidget {
  final VibrationPattern pattern;
  final bool selected;
  final VoidCallback onTap;

  const _VibrationTile({
    required this.pattern,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      title: Text(pattern.label),
      subtitle: Text(
        pattern == VibrationPattern.none
            ? 'No vibration'
            : '${pattern.pattern.length ~/ 2} pulses',
      ),
      trailing: selected
          ? Icon(Icons.radio_button_checked_rounded, color: cs.primary)
          : const Icon(Icons.radio_button_off_rounded),
      onTap: onTap,
    );
  }
}

class _FullScreenIntentWarningCard extends StatelessWidget {
  final VoidCallback onFix;
  const _FullScreenIntentWarningCard({required this.onFix});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0,
      ),
      child: Card(
        color: cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.fullscreen_exit_rounded, color: cs.error),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Full-Screen Alarm not allowed',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: cs.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Android 14+ requires explicit permission for alarms to open '
                'automatically on the lock screen. Without this, alarms will '
                'only show a silent notification.\n\n'
                'Tap below → find "Premium Todo" → enable "Allow full-screen '
                'notifications".',
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onErrorContainer.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonal(
                onPressed: onFix,
                style: FilledButton.styleFrom(
                  backgroundColor: cs.error,
                  foregroundColor: cs.onError,
                ),
                child: const Text('Open App Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExactAlarmWarningCard extends StatelessWidget {
  final VoidCallback onFix;
  const _ExactAlarmWarningCard({required this.onFix});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0,
      ),
      child: Card(
        color: cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.alarm_off_rounded, color: cs.error),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Exact Alarm permission not granted',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: cs.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Without this permission, alarms will NOT fire on time on Android 12+. '
                'Tap below to grant it.',
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onErrorContainer.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonal(
                onPressed: onFix,
                style: FilledButton.styleFrom(
                  backgroundColor: cs.error,
                  foregroundColor: cs.onError,
                ),
                child: const Text('Grant Exact Alarm Permission'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BatteryOptWarningCard extends StatelessWidget {
  final VoidCallback onFix;
  const _BatteryOptWarningCard({required this.onFix});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, 0,
      ),
      child: Card(
        color: cs.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.battery_alert_rounded, color: cs.error),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Battery optimization is ON',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: cs.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Alarms may not fire when your phone is asleep or the app is closed. '
                'Tap below to disable battery optimization for this app.',
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onErrorContainer.withValues(alpha: 0.85),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.tonal(
                onPressed: onFix,
                style: FilledButton.styleFrom(
                  backgroundColor: cs.error,
                  foregroundColor: cs.onError,
                ),
                child: const Text('Disable Battery Optimization'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              letterSpacing: 1.2,
            ),
      ),
    );
  }
}
