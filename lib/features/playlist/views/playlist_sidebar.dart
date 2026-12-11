import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/player_frame/controller/navigation_context_controller.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/features/skin/controller/skin_controller.dart';
import 'package:rein_player/features/skin/views/skin_playlist.dart';

import 'playlist_palette.dart';

import 'album_content.dart';
import 'browser_path_bar.dart';
import 'all_albums.dart';

class RpPlaylistSideBar extends StatelessWidget {
  const RpPlaylistSideBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final palette = PlaylistPalette.current;
      final skin = SkinController.to.activeSkin.value?.playlist;
      final browsing = AlbumContentController.to.isBrowsing.value;

      return GestureDetector(
        onTap: () {
          NavigationContextController.to.switchToPlaylist();
        },
        child: Container(
          decoration: BoxDecoration(color: palette.panelBackground),
          width: PlaylistController.to.playlistWindowWidth.value,
          height: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.max,
            children: [
              /// Skin title strip (PotPlayer skins only)
              if (skin != null) SkinPlaylistHeader(skin: skin),

              /// Album tabs (This PC lives at the right end of this row)
              const RpAllAlbums(),

              /// Current folder, only while browsing This PC
              if (browsing) const RpBrowserPathBar(),

              /// Current playlist files
              const Expanded(child: AlbumContent()),

              /// Skin button row (PotPlayer skins only)
              if (skin != null) SkinPlaylistBottomBar(skin: skin),
            ],
          ),
        ),
      );
    });
  }
}
