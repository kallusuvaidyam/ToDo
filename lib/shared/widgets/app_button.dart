import 'package:flutter/material.dart';

import '../../core/constants/app_spacing.dart';
import '../extensions/context_extensions.dart';

enum ButtonVariant { primary, secondary, ghost }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final ButtonVariant variant;
  final bool fullWidth;

  const AppButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.icon,
    this.variant = ButtonVariant.primary,
    this.fullWidth = true,
  });

  @override
  Widget build(BuildContext context) {
    final child = isLoading
        ? ExcludeSemantics(
            // The button itself carries semanticsLabel: 'Loading…' below;
            // exclude the spinner so screen readers don't announce it twice.
            child: SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                valueColor: AlwaysStoppedAnimation(
                  variant == ButtonVariant.primary
                      ? context.colors.onPrimary
                      : context.colors.primary,
                ),
              ),
            ),
          )
        : Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20),
                AppSpacing.hSm,
              ],
              Text(label),
            ],
          );

    // When loading, override the semantic label so screen readers announce
    // "Loading…" instead of trying to read the hidden spinner child.
    final semanticsLabel = isLoading ? 'Loading…' : label;
    // Wrap in a Tooltip that doubles as a semantic label during loading so
    // VoiceOver / TalkBack users know the button purpose even when the text
    // label is replaced by a spinner.
    final tooltip = isLoading ? 'Loading…' : label;

    switch (variant) {
      case ButtonVariant.primary:
        return Tooltip(
          message: tooltip,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            child: Semantics(label: semanticsLabel, child: child),
          ),
        );
      case ButtonVariant.secondary:
        return Tooltip(
          message: tooltip,
          child: OutlinedButton(
            onPressed: isLoading ? null : onPressed,
            child: Semantics(label: semanticsLabel, child: child),
          ),
        );
      case ButtonVariant.ghost:
        return Tooltip(
          message: tooltip,
          child: TextButton(
            onPressed: isLoading ? null : onPressed,
            child: Semantics(label: semanticsLabel, child: child),
          ),
        );
    }
  }
}
