import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/skin/controller/skin_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';

/// Colors used by the playlist panel. Without a skin these are exactly the
/// colors the panel always had; with a PotPlayer skin they come from the
/// skin's playlist sprite.
///
/// Read [current] inside an `Obx` so the panel repaints when the skin changes.
class PlaylistPalette {
  const PlaylistPalette({
    required this.panelBackground,
    required this.headerBackground,
    required this.line,
    required this.text,
    required this.iconText,
    required this.highlightText,
    required this.currentText,
    required this.selectedBackground,
    required this.tabText,
    required this.tabSelectedText,
    required this.tabBackground,
    required this.tabSelectedBackground,
  });

  final Color panelBackground;

  /// Strip behind the "Playlist" source tab and the album tabs.
  final Color headerBackground;
  final Color line;

  /// Normal row text.
  final Color text;

  /// Normal row icon.
  final Color iconText;

  /// Hovered / selected row.
  final Color highlightText;

  /// The playing item (and the folders leading to it).
  final Color currentText;
  final Color selectedBackground;
  final Color tabText;
  final Color tabSelectedText;
  final Color tabBackground;
  final Color tabSelectedBackground;

  static const PlaylistPalette defaults = PlaylistPalette(
    panelBackground: RpColors.gray_800,
    headerBackground: RpColors.gray_900,
    line: RpColors.black,
    text: RpColors.black_300,
    iconText: RpColors.white,
    highlightText: RpColors.accent,
    currentText: RpColors.accent,
    selectedBackground: Color(0x00000000),
    tabText: RpColors.black_300,
    tabSelectedText: RpColors.black_300,
    tabBackground: Color(0x00000000),
    tabSelectedBackground: Color(0x00000000),
  );

  static PlaylistPalette get current {
    if (!Get.isRegistered<SkinController>()) return defaults;
    final theme = SkinController.to.activeSkin.value?.playlist?.theme;
    if (theme == null) return defaults;
    return PlaylistPalette(
      panelBackground: theme.background,
      headerBackground: theme.tabBackground,
      line: theme.line,
      text: theme.text,
      iconText: theme.text,
      highlightText: theme.selectedText,
      currentText: theme.currentText,
      selectedBackground: theme.selectedBackground,
      tabText: theme.tabText,
      tabSelectedText: theme.tabSelectedText,
      tabBackground: theme.tabBackground,
      tabSelectedBackground: theme.tabSelectedBackground,
    );
  }
}
