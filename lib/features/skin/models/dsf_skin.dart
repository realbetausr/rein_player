import 'dart:typed_data';
import 'dart:ui';

/// A rectangle inside a skin sprite sheet (e.g. `Main.png`).
class SkinRect {
  const SkinRect(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  bool get isEmpty => width <= 0 || height <= 0;

  Rect toRect() => Rect.fromLTWH(left, top, width, height);
}

/// Where an element sits inside its parent bar, using PotPlayer's rules:
///
/// * `Left >= 0`            -> distance from the left edge
/// * `Left < 0`             -> distance from the right edge (`W + Left`)
/// * `HoriCenter`           -> centered, `Left` is an offset from the center
/// * `Width < 0`            -> stretches to `W + Width` (right margin)
/// * `VertCenter`           -> centered vertically, `Top` is an offset
/// * `VisParentMinWidth`    -> hidden while the parent is narrower than this
class SkinPlacement {
  const SkinPlacement({
    this.left = 0,
    this.top = 0,
    this.width = 0,
    this.height = 0,
    this.horiCenter = false,
    this.vertCenter = false,
    this.visParentMinWidth = 0,
  });

  final double left;
  final double top;
  final double width;
  final double height;
  final bool horiCenter;
  final bool vertCenter;
  final double visParentMinWidth;

  bool isVisibleIn(Size parent) => parent.width >= visParentMinWidth;

  Rect resolve(Size parent) {
    final w = width < 0 ? (parent.width + width - left) : width;
    final h = height;

    double x;
    if (horiCenter) {
      x = (parent.width - w) / 2 + left;
    } else if (left < 0) {
      x = parent.width + left;
    } else {
      x = left;
    }

    final y = vertCenter ? (parent.height - h) / 2 + top : top;
    return Rect.fromLTWH(x, y, w < 0 ? 0 : w, h);
  }
}

class SkinButton {
  const SkinButton({
    required this.cmdId,
    required this.altCmdId,
    required this.tooltip,
    required this.placement,
    required this.source,
    required this.autoVisible,
  });

  final String cmdId;
  final String? altCmdId;
  final String? tooltip;
  final SkinPlacement placement;

  /// Position of the *normal* state in the sprite sheet. PotPlayer lays the
  /// states out horizontally: normal, hover (+width), pressed (+2*width).
  final SkinRect source;

  /// `AutoVisible` toggles between variants of the same command (e.g. mute on
  /// / mute off). `null` means "always visible".
  final int? autoVisible;
}

class SkinSlider {
  const SkinSlider({
    required this.cmdId,
    required this.placement,
    required this.image,
    required this.backImage,
    required this.thumb,
  });

  final String cmdId;
  final SkinPlacement placement;

  /// Filled (elapsed / current) part of the track.
  final SkinRect image;

  /// Background part of the track, when the skin defines one.
  final SkinRect backImage;

  /// The draggable thumb.
  final SkinRect thumb;
}

class SkinLabel {
  const SkinLabel({
    required this.cmdId,
    required this.text,
    required this.placement,
    required this.fontSize,
    required this.color,
  });

  final String? cmdId;
  final String? text;
  final SkinPlacement placement;
  final double fontSize;
  final Color color;
}

enum SkinBarRole { controls, timeline }

/// One horizontal strip of the player (`<Static Align='Bottom'>`).
class SkinBar {
  const SkinBar({
    required this.role,
    required this.height,
    required this.background,
    required this.buttons,
    required this.sliders,
    required this.labels,
  });

  final SkinBarRole role;
  final double height;
  final SkinRect background;
  final List<SkinButton> buttons;
  final List<SkinSlider> sliders;
  final List<SkinLabel> labels;
}

/// A pixel in a sprite sheet. PotPlayer skins define colors by pointing at a
/// pixel of the sprite instead of writing a color value.
class SkinPoint {
  const SkinPoint(this.x, this.y);

  final int x;
  final int y;
}

class PlaylistButtonSpec {
  const PlaylistButtonSpec({
    required this.cmdId,
    required this.source,
    required this.alignRight,
  });

  final String cmdId;

  /// Normal state in the playlist sprite; hover/pressed follow at +width, +2*width.
  final SkinRect source;
  final bool alignRight;
}

/// The `<PlaylistSkinArea>` of a skin, still as coordinates.
class PlaylistSkinSpec {
  const PlaylistSkinSpec({
    required this.spriteName,
    required this.colorPoints,
    required this.tabNormal,
    required this.tabSelected,
    required this.headerHeight,
    required this.headerBackground,
    required this.titleColorPoint,
    required this.bottomHeight,
    required this.bottomBackground,
    required this.buttons,
  });

  final String spriteName;

  /// Keys: selBkgnd, frame, bkgnd1, bkgnd2, curText, selText, text,
  /// playedText, line, albumTabText, albumTabSelText.
  final Map<String, SkinPoint> colorPoints;

  /// Pixels inside the sprite's tab cells; their color is used as the tab
  /// background (normal / selected).
  final SkinPoint? tabNormal;
  final SkinPoint? tabSelected;

  final double headerHeight;
  final SkinRect? headerBackground;
  final SkinPoint? titleColorPoint;
  final double bottomHeight;
  final SkinRect? bottomBackground;
  final List<PlaylistButtonSpec> buttons;
}

/// A parsed `.dsf` skin. Pure data - no dart:ui images are decoded here so the
/// parser stays testable without a Flutter engine.
class DsfSkin {
  const DsfSkin({
    required this.name,
    required this.spriteName,
    required this.spriteBytes,
    required this.logoBytes,
    required this.controlsBar,
    required this.timelineBar,
    required this.titleBarBackground,
    required this.timeTextColor,
    this.playlist,
    this.playlistSpriteBytes,
  });

  final String name;
  final String spriteName;
  final Uint8List spriteBytes;
  final Uint8List? logoBytes;
  final SkinBar controlsBar;
  final SkinBar timelineBar;
  final SkinRect? titleBarBackground;
  final Color timeTextColor;
  final PlaylistSkinSpec? playlist;
  final Uint8List? playlistSpriteBytes;
}

class SkinFormatException implements Exception {
  SkinFormatException(this.message);
  final String message;

  @override
  String toString() => message;
}
