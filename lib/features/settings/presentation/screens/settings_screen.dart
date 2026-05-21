import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        children: [
          const _SectionHeader('Account'),
          ListTile(
            leading: UserAvatar(
              initials: user?.initials ?? 'U',
              photoUrl: user?.photoUrl,
              radius: 20,
            ),
            title: Text(user?.displayName ?? 'Guest'),
            subtitle: Text(user?.email ??
                (user?.isGuest ?? false ? 'Guest session' : 'Not signed in'),),
            trailing: const Icon(Icons.chevron_right_rounded),
onTap: () => context.go('/profile'),
          ),
          const Divider(),
          const _SectionHeader('Appearance'),
          ListTile(
            leading: const Icon(Icons.brightness_6_outlined),
            title: const Text('Theme'),
            subtitle: Text(_themeLabel(themeMode)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _showThemePicker(context, ref),
          ),
          const Divider(),
          const _SectionHeader('Alarm'),
          ListTile(
            leading: const Icon(Icons.alarm_rounded),
            title: const Text('Alarm Settings'),
            subtitle: const Text('Sound, ringtone & vibration pattern'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/alarm-settings'),
          ),
          const Divider(),
          const _SectionHeader('Task Data'),
          ListTile(
            leading: const Icon(Icons.archive_outlined),
            title: const Text('Archived tasks'),
            subtitle: const Text('View and restore archived items'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/archived'),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline_rounded),
            title: const Text('Trash'),
            subtitle: const Text('Deleted tasks live here temporarily'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push('/trash'),
          ),
          const Divider(),
          const _SectionHeader('Support'),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Report a Bug'),
            subtitle: const Text('Tell us what went wrong'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => const _BugReportSheet(),
            ),
          ),
          const Divider(),
          const _SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline_rounded),
            title: Text('Version'),
            subtitle: Text(AppConstants.appVersion),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacy policy'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => context.push('/policy'),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Terms of service'),
            trailing: const Icon(Icons.open_in_new_rounded, size: 18),
            onTap: () => context.showSnack('Add your terms URL'),
          ),
          const Divider(),
          ListTile(
            leading: Icon(Icons.logout_rounded, color: context.colors.error),
            title: Text(
              'Sign out',
              style: TextStyle(color: context.colors.error),
            ),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('Sign out?'),
                  content: const Text(
                    'You can sign back in at any time. Your local data stays on this device.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await ref.read(authControllerProvider.notifier).signOut();
                if (context.mounted) context.go('/login');
              }
            },
          ),
        ],
      ),
    );
  }

  String _themeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'Follow system';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  void _showThemePicker(BuildContext context, WidgetRef ref) {
    final current = ref.read(themeModeProvider);
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: ThemeMode.values.map((mode) {
            final cs = Theme.of(context).colorScheme;
            return ListTile(
              title: Text(_themeLabel(mode)),
              trailing: current == mode
                  ? Icon(Icons.radio_button_checked_rounded, color: cs.primary)
                  : const Icon(Icons.radio_button_off_rounded),
              onTap: () {
                ref.read(themeModeProvider.notifier).setMode(mode);
                Navigator.pop(context);
              },
            );
          }).toList(),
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
        style: context.text.labelLarge?.copyWith(
          color: context.colors.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

class _BugReportSheet extends StatefulWidget {
  const _BugReportSheet();

  @override
  State<_BugReportSheet> createState() => _BugReportSheetState();
}

class _BugReportSheetState extends State<_BugReportSheet> {
  final _controller = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final description = _controller.text.trim();
    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the issue first')),
      );
      return;
    }

    setState(() => _sending = true);

    final body = '''
Bug Report — ${AppConstants.appName} v${AppConstants.appVersion}

--- Issue Description ---
$description

--- Device Info ---
App Version: ${AppConstants.appVersion}
''';

    final uri = Uri(
      scheme: 'mailto',
      path: 'ritesh.yadav@suvaidyam.com',
      queryParameters: {
        'subject': 'Bug Report — ${AppConstants.appName} v${AppConstants.appVersion}',
        'body': body,
      },
    );
    if (!await launchUrl(uri)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No email app found on this device')),
        );
      }
    }

    setState(() => _sending = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg + bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bug_report_outlined, color: context.colors.primary),
              const SizedBox(width: AppSpacing.sm),
              Text('Report a Bug', style: context.text.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Describe what happened and we\'ll look into it.',
            style: context.text.bodySmall
                ?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            maxLines: 5,
            autofocus: true,
            decoration: const InputDecoration(
              hintText:
                  'e.g. "App crashed when I tried to save a task with an attachment."',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'App version: ${AppConstants.appVersion}  •  Will be shared via your device\'s share sheet',
            style: context.text.labelSmall
                ?.copyWith(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _sending ? null : _send,
              icon: _sending
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_rounded),
              label: const Text('Send Report'),
            ),
          ),
        ],
      ),
    );
  }
}
