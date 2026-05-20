import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/services/ringtone_service.dart';
import '../providers/alarm_providers.dart';

class RingtonePickerScreen extends ConsumerStatefulWidget {
  const RingtonePickerScreen({super.key});

  @override
  ConsumerState<RingtonePickerScreen> createState() =>
      _RingtonePickerScreenState();
}

class _RingtonePickerScreenState extends ConsumerState<RingtonePickerScreen>
    with WidgetsBindingObserver {
  List<RingtoneInfo>? _ringtones;
  bool _loading = true;
  String? _playingUri;
  String? _selectedUri;
  String? _selectedTitle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final prefs = ref.read(alarmPreferencesProvider);
    _selectedUri = prefs.systemRingtoneUri;
    _selectedTitle = prefs.systemRingtoneTitle;
    _fetchRingtones();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      RingtoneService.instance.stop();
      if (mounted) setState(() => _playingUri = null);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    RingtoneService.instance.stop();
    super.dispose();
  }

  Future<void> _fetchRingtones() async {
    final list = await RingtoneService.instance.getRingtones(
      type: RingtoneType.all,
    );
    if (mounted) {
      setState(() {
        _ringtones = list;
        _loading = false;
      });
    }
  }

  Future<void> _tapRingtone(RingtoneInfo info) async {
    if (_playingUri == info.uri) {
      await RingtoneService.instance.stop();
      setState(() => _playingUri = null);
      return;
    }
    await RingtoneService.instance.stop();
    setState(() {
      _playingUri = info.uri;
      _selectedUri = info.uri;
      _selectedTitle = info.title;
    });
    try {
      await RingtoneService.instance.play(info.uri);
    } catch (e) {
      if (mounted) {
        setState(() => _playingUri = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not play ringtone: $e')),
        );
      }
    }
  }

  Future<void> _save() async {
    await RingtoneService.instance.stop();
    if (_selectedUri != null && _selectedTitle != null) {
      final prefs = ref.read(alarmPreferencesProvider);
      await prefs.setSystemRingtone(_selectedUri!, _selectedTitle!);
      await ref
          .read(alarmSoundTypeProvider.notifier)
          .set(AlarmSoundType.systemRingtone);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Ringtone'),
        actions: [
          TextButton(
            onPressed: _selectedUri != null ? _save : null,
            child: const Text('Save'),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _ringtones == null || _ringtones!.isEmpty
              ? const Center(child: Text('No ringtones found'))
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: AppSpacing.huge),
                  itemCount: _ringtones!.length,
                  itemBuilder: (context, index) {
                    final info = _ringtones![index];
                    final isSelected = _selectedUri == info.uri;
                    final isPlaying = _playingUri == info.uri;

                    return ListTile(
                      leading: Icon(
                        isPlaying
                            ? Icons.volume_up_rounded
                            : Icons.music_note_rounded,
                        color: isSelected || isPlaying ? cs.primary : null,
                      ),
                      title: Text(
                        info.title,
                        style: TextStyle(
                          color: isSelected ? cs.primary : null,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.normal,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(
                              Icons.check_circle_rounded,
                              color: cs.primary,
                            )
                          : null,
                      onTap: () => _tapRingtone(info),
                    );
                  },
                ),
    );
  }
}
