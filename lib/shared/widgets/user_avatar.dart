import 'dart:io';

import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';

class UserAvatar extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final double radius;
  final double? fontSize;

  const UserAvatar({
    super.key,
    required this.initials,
    this.photoUrl,
    required this.radius,
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final imageProvider = _imageProvider(photoUrl);
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: context.colors.primary.withValues(alpha: 0.15),
      backgroundImage: imageProvider,
      child: imageProvider == null
          ? Text(
              initials,
              style: TextStyle(
                color: context.colors.primary,
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );

    if (imageProvider == null) return avatar;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _showPreview(context, imageProvider),
        child: avatar,
      ),
    );
  }

  ImageProvider<Object>? _imageProvider(String? photoUrl) {
    if (photoUrl == null || photoUrl.trim().isEmpty) return null;

    if (photoUrl.startsWith('http://') || photoUrl.startsWith('https://')) {
      return NetworkImage(photoUrl);
    }

    final file = File(photoUrl);
    if (!file.existsSync()) return null;
    return FileImage(file);
  }

  void _showPreview(BuildContext context, ImageProvider<Object> imageProvider) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.86),
      builder: (dialogContext) => Dialog.fullscreen(
        backgroundColor: Colors.transparent,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4,
                child: Image(
                  image: imageProvider,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 24,
              right: 24,
              child: IconButton.filled(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
