import 'dart:ui';

/// Colors resolved from a skin's playlist sprite (see [PlaylistSkinSpec]).
class PlaylistTheme {
  const PlaylistTheme({
    required this.background,
    required this.selectedBackground,
    required this.line,
    required this.text,
    required this.selectedText,
    required this.currentText,
    required this.playedText,
    required this.tabText,
    required this.tabSelectedText,
    required this.tabBackground,
    required this.tabSelectedBackground,
    required this.headerTitle,
  });

  final Color background;
  final Color selectedBackground;
  final Color line;
  final Color text;
  final Color selectedText;

  /// The item that is currently playing.
  final Color currentText;
  final Color playedText;
  final Color tabText;
  final Color tabSelectedText;
  final Color tabBackground;
  final Color tabSelectedBackground;
  final Color headerTitle;
}
