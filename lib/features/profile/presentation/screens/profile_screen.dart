import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/validators.dart';
import '../../../../shared/extensions/context_extensions.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../../shared/widgets/user_avatar.dart';
import '../../../achievements/domain/entities/user_level.dart';
import '../../../achievements/presentation/providers/achievement_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _picker = ImagePicker();
  late final TextEditingController _name;
  bool _loading = false;
  bool _pickingImage = false;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _name = TextEditingController(text: user?.displayName ?? '');
    _photoPath = user?.photoUrl;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    final err = await ref.read(authControllerProvider.notifier).updateProfile(
          displayName: _name.text.trim(),
          photoUrl: _photoPath,
        );
    if (!mounted) return;
    setState(() => _loading = false);
    if (err != null) {
      context.showSnack(err, isError: true);
    } else {
      context.showSnack('Profile updated');
    }
  }

  Future<void> _pickPhoto() async {
    setState(() => _pickingImage = true);
    try {
      final picked = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1200,
      );
      if (picked == null || !mounted) return;

      final docsDir = await getApplicationDocumentsDirectory();
      final extension = path.extension(picked.path).ifEmpty('.jpg');
      final previousPhotoPath = _photoPath;
      final savedFile = File(
        path.join(
          docsDir.path,
          'profile_avatar_${DateTime.now().millisecondsSinceEpoch}$extension',
        ),
      );

      if (previousPhotoPath != null && previousPhotoPath.trim().isNotEmpty) {
        final previousFile = File(previousPhotoPath);
        if (await previousFile.exists()) {
          await previousFile.delete();
        }
      }
      await File(picked.path).copy(savedFile.path);

      final err = await ref.read(authControllerProvider.notifier).updateProfile(
            photoUrl: savedFile.path,
          );

      if (err != null) {
        if (await savedFile.exists()) {
          await savedFile.delete();
        }
        if (!mounted) return;
        context.showSnack(err, isError: true);
        return;
      }

      if (!mounted) return;
      setState(() => _photoPath = savedFile.path);
      context.showSnack('Profile photo updated');
    } catch (_) {
      if (!mounted) return;
      context.showSnack('Could not pick image', isError: true);
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final level = ref.watch(userLevelProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Center(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                UserAvatar(
                  initials: user?.initials ?? 'U',
                  photoUrl: _photoPath,
                  radius: 48,
                  fontSize: context.text.displayMedium?.fontSize,
                  frameTier: level.frameTier,
                ),
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: FilledButton(
                    onPressed: _pickingImage ? null : _pickPhoto,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(40, 40),
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                    ),
                    child: _pickingImage
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: context.colors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.photo_camera_outlined, size: 18),
                  ),
                ),
              ],
            ),
          ),
          AppSpacing.vMd,
          // Level badge
          Center(
            child: _LevelBadge(level: level),
          ),
          AppSpacing.vXs,
          Center(
            child: TextButton.icon(
              onPressed: _pickingImage ? null : _pickPhoto,
              icon: const Icon(Icons.image_outlined),
              label: const Text('Upload DP from gallery'),
            ),
          ),
          AppSpacing.vMd,
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(
              labelText: 'Display name',
              prefixIcon: Icon(Icons.person_outline_rounded),
            ),
            validator: (v) => Validators.required(v, field: 'Name'),
          ),
          AppSpacing.vMd,
          TextFormField(
            initialValue: user?.email ?? '',
            readOnly: true,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.mail_outline_rounded),
            ),
          ),
          AppSpacing.vXl,
          AppButton(
            label: 'Save changes',
            onPressed: _save,
            isLoading: _loading,
          ),
        ],
      ),
    );
  }
}

extension on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}

class _LevelBadge extends StatelessWidget {
  final UserLevel level;
  const _LevelBadge({required this.level});

  @override
  Widget build(BuildContext context) {
    final hasTier = level.frameTier != FrameTier.none;
    final color = hasTier
        ? level.frameTier.solidColor
        : Theme.of(context).colorScheme.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.military_tech_rounded, size: 15, color: color),
          const SizedBox(width: 5),
          Text(
            'Level ${level.level} · ${level.title}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (hasTier) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                level.frameTier.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
