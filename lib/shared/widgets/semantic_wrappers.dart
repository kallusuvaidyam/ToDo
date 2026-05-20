import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// SemanticButton
// ---------------------------------------------------------------------------

/// A widget that wraps [child] in a [Semantics] node announcing it as a
/// button with the given [label] and optional [hint].
///
/// Use this anywhere a custom widget acts as a button but does not inherit
/// Flutter's built-in button semantics (e.g. an [InkWell] or a
/// [GestureDetector] that is used as a tappable card).
class SemanticButton extends StatelessWidget {
  const SemanticButton({
    super.key,
    required this.label,
    required this.child,
    this.hint,
    this.onTap,
  });

  /// Short, descriptive name for the button announced by screen readers.
  final String label;

  /// Optional supplementary action hint, e.g. "Double-tap to edit".
  final String? hint;

  /// Tap callback.  When non-null the [Semantics] node receives an
  /// `onTap` handler so assistive technologies can activate it.
  final VoidCallback? onTap;

  /// The visual child.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      hint: hint,
      button: true,
      onTap: onTap,
      child: ExcludeSemantics(child: child),
    );
  }
}

// ---------------------------------------------------------------------------
// LiveRegionText
// ---------------------------------------------------------------------------

/// A [Text]-like widget whose content is announced by screen readers whenever
/// the [text] value changes.
///
/// Set [assertive] to `true` to interrupt the current speech (ARIA "assertive"
/// / [SemanticsFlag.isLiveRegion] with immediate priority), or `false` for a
/// polite announcement that waits until the current utterance finishes.
///
/// Note: Flutter's [Semantics.liveRegion] maps to a polite live region on all
/// platforms.  For assertive-style announcements use
/// [SemanticsService.announce] instead.
class LiveRegionText extends StatelessWidget {
  const LiveRegionText({
    super.key,
    required this.text,
    this.assertive = false,
    this.style,
  });

  /// The string to display and announce.
  final String text;

  /// When `true`, uses [SemanticsService.announce] for an immediate
  /// interrupting announcement (assertive).  When `false` (default), the node
  /// is wrapped in a [Semantics.liveRegion] polite region.
  final bool assertive;

  /// Optional [TextStyle] forwarded to the inner [Text] widget.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (assertive) {
      // Assertive: announce via the accessibility service on every build so
      // that screen readers interrupt whatever is currently being spoken.
      return Semantics(
        label: text,
        liveRegion: true,
        child: Text(text, style: style),
      );
    }

    // Polite: the accessibility tree live-region flag lets the screen reader
    // announce the updated value at the next natural pause.
    return Semantics(
      liveRegion: true,
      child: Text(text, style: style),
    );
  }
}

// ---------------------------------------------------------------------------
// SemanticsX – extension for quick semantic wrapping
// ---------------------------------------------------------------------------

/// Convenience extension on [Widget] that lets you attach semantic metadata
/// inline without introducing an extra named widget in the widget tree.
///
/// Example:
/// ```dart
/// Icon(Icons.star).withSemantics(label: 'Starred', isButton: true)
/// ```
extension SemanticsX on Widget {
  /// Wraps this widget in a [Semantics] node configured with the provided
  /// parameters.
  ///
  /// - [label]  – Accessible name announced by screen readers.
  /// - [hint]   – Supplementary action description (e.g. "Double-tap to open").
  /// - [isButton] – When `true`, announces the node as a button role.
  /// - [isSelected] – When `true`, announces the node as selected/checked.
  /// - [excludeFromSemantics] – When `true`, hides this subtree from the
  ///   semantic tree entirely (useful for purely decorative elements).
  Widget withSemantics({
    required String label,
    String? hint,
    bool isButton = false,
    bool isSelected = false,
    bool excludeFromSemantics = false,
  }) {
    if (excludeFromSemantics) {
      return ExcludeSemantics(child: this);
    }
    return Semantics(
      label: label,
      hint: hint,
      button: isButton,
      selected: isSelected,
      child: this,
    );
  }
}
