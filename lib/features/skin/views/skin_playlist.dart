import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import '../controller/skin_controller.dart';
import 'skin_controls.dart';
import 'skin_painters.dart';

/// Title strip at the top of the playlist panel: list icon, "Playlist" and a
/// close button, drawn from the skin's playlist sprite.
class SkinPlaylistHeader extends StatelessWidget {
  const SkinPlaylistHeader({super.key, required this.skin});

  final LoadedPlaylistSkin skin;

  @override
  Widget build(BuildContext context) {
    final spec = skin.spec;
    final close = spec.buttons
        .where((b) => b.cmdId == 'ID_PLAYLIST_WINDOW')
        .firstOrNull;

    return SizedBox(
      height: spec.headerHeight,
      width: double.infinity,
      child: Stack(
        children: [
          if (spec.headerBackground != null)
            Positioned.fill(
              child: CustomPaint(
                painter: SkinCappedStripPainter(skin.sprite, spec.headerBackground!),
              ),
            ),
          Positioned(
            left: 40,
            top: 0,
            bottom: 0,
            child: Center(
              child: Text(
                LocaleKeys.menuPlaylist.tr,
                style: TextStyle(
                  color: skin.theme.headerTitle,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
          if (close != null)
            Positioned(
              right: 5,
              top: 0,
              width: close.source.width,
              height: close.source.height,
              child: SkinSpriteButton(
                sprite: skin.sprite,
                source: close.source,
                onTap: PlaylistController.to.togglePlaylistWindow,
              ),
            ),
        ],
      ),
    );
  }
}

/// Button row at the bottom of the playlist panel.
///
/// Only commands with a real ReinPlayer equivalent are shown: the skin's
/// Add and Delete buttons. Move up/down/top/bottom are hidden because the
/// playlist mirrors folder contents and has no manual item order.
class SkinPlaylistBottomBar extends StatelessWidget {
  const SkinPlaylistBottomBar({super.key, required this.skin});

  final LoadedPlaylistSkin skin;

  static const double _edge = 3;
  static const double _gap = 2;

  void _removeSelected() {
    final c = AlbumContentController.to;
    if (c.isBrowsing.value) return; // This PC shows the disk, not a playlist
    final i = c.selectedIndex.value;
    if (i < 0 || i >= c.currentContent.length) return;
    c.removeItemFromPlaylist(c.currentContent[i]);
  }

  @override
  Widget build(BuildContext context) {
    final spec = skin.spec;
    final actions = <String, VoidCallback>{
      'CMD_PLAYLIST_ADD': PlaylistController.to.showAddPlaylistModal,
      'CMD_PLAYLIST_DEL': _removeSelected,
    };

    final children = <Widget>[];
    var rightOffset = _edge; // spec lists right-aligned buttons edge-first
    for (final b in spec.buttons) {
      final onTap = actions[b.cmdId];
      if (onTap == null || !b.alignRight) continue;
      children.add(Positioned(
        right: rightOffset,
        top: (spec.bottomHeight - b.source.height) / 2,
        width: b.source.width,
        height: b.source.height,
        child: SkinSpriteButton(sprite: skin.sprite, source: b.source, onTap: onTap),
      ));
      rightOffset += b.source.width + _gap;
    }

    return SizedBox(
      height: spec.bottomHeight,
      width: double.infinity,
      child: Stack(
        children: [
          if (spec.bottomBackground != null)
            Positioned.fill(
              child: CustomPaint(
                painter: SkinBackgroundPainter(skin.sprite, spec.bottomBackground!),
              ),
            ),
          ...children,
        ],
      ),
    );
  }
}
