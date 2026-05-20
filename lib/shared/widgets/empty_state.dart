import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../extensions/context_extensions.dart';

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // liveRegion tells screen readers to announce this widget automatically
      // when it appears in the tree (e.g. after filtering empties a list).
      liveRegion: true,
      label: '$title. $message',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: context.colors.primaryContainer.withOpacity(0.4),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 44,
                  color: context.colors.primary,
                ),
              ),
              AppSpacing.vXl,
              Text(
                title,
                style: context.text.titleLarge,
                textAlign: TextAlign.center,
              ),
              AppSpacing.vSm,
              Text(
                message,
                style: context.text.bodyMedium?.copyWith(
                  color: context.colors.onSurface.withOpacity(0.65),
                ),
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onAction != null) ...[
                AppSpacing.vXl,
                FilledButton.tonal(
                  onPressed: onAction,
                  child: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
