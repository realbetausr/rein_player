import 'dart:ui';

/// Colors for dialogs, derived from a skin's main sprite.
class SkinDialogColors {
  const SkinDialogColors({
    required this.surface,
    required this.card,
    required this.control,
    required this.dim,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.mutedText,
  });

  /// Dialog background.
  final Color surface;

  /// Inset areas (text fields, value chips, list tiles).
  final Color card;

  /// Neutral button fill.
  final Color control;

  /// Borders and hint text.
  final Color dim;
  final Color accent;

  /// Text/icon color that stays readable on [accent].
  final Color onAccent;
  final Color text;
  final Color mutedText;
}
