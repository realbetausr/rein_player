import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/features/playlist/controller/album_controller.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';
import 'package:rein_player/utils/constants/rp_keys.dart';

import 'playlist_palette.dart';
import 'add_new_playlist_button.dart';

class RpAllAlbums extends StatelessWidget {
  const RpAllAlbums({
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: Obx(
        () {
          return ListView.builder(
            itemCount: AlbumController.to.albums.length + 2,
            scrollDirection: Axis.horizontal,
            itemBuilder: (BuildContext context, int index) {
              // After the last playlist: This PC. New playlists are inserted
              // before it, so they push it to the right.
              if (index == AlbumController.to.albums.length) {
                return const _ThisPcTab();
              }
              if (index == AlbumController.to.albums.length + 1) {
                return const RpAddNewPlaylistButton();
              }

              final album = AlbumController.to.albums[index];
              return Obx(
                () {
                  final palette = PlaylistPalette.current;
                  final isSelectedTab =
                      !AlbumContentController.to.isBrowsing.value &&
                          AlbumController.to.selectedAlbumIndex.value == index;
                  return Container(
                  height: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: isSelectedTab
                        ? palette.tabSelectedBackground
                        : palette.tabBackground,
                    border: Border(
                      left: index == 0
                          ? BorderSide.none
                          : BorderSide(
                              width: 1,
                              color: palette.line,
                            ),
                      bottom: isSelectedTab
                          ? BorderSide.none
                          : BorderSide(
                              width: 1,
                              color: palette.line,
                            ),
                    ),
                  ),
                  child: Row(
                     mainAxisAlignment:  MainAxisAlignment.spaceBetween,
                    children: [
                      /// album name
                      InkWell(
                        onTap: () {
                          AlbumContentController.to.showPlaylistSource();
                          AlbumController.to.updateSelectedAlbumIndex(index);
                        },
                        mouseCursor: SystemMouseCursors.click,
                        child: Container(
                          color: Colors.transparent,
                          child: Center(
                            child: Text(
                              album.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall!
                                  .copyWith(
                                    color: isSelectedTab
                                        ? palette.tabSelectedText
                                        : palette.tabText,
                                  ),
                            ),
                          ),
                        ),
                      ),

                      if(album.id != RpKeysConstants.defaultAlbumKey)
                      const SizedBox(width: 12),

                      if(album.id != RpKeysConstants.defaultAlbumKey)
                      InkWell(
                        onTap: () => AlbumController.to.removeAlbumFromList(album),
                        mouseCursor: SystemMouseCursors.click,
                        child: const Icon(Icons.close, size: 14,),
                      )
                    ],
                  ),
                );
                },
              );
            },
          );
        },
      ),
    );
  }
}

/// "This PC" tab: sits right after the last playlist tab in the same row.
class _ThisPcTab extends StatelessWidget {
  const _ThisPcTab();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final palette = PlaylistPalette.current;
      final content = AlbumContentController.to;
      final selected = content.isBrowsing.value;
      return InkWell(
        onTap: selected ? null : content.openThisPc,
        mouseCursor: SystemMouseCursors.click,
        child: Container(
          height: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? palette.tabSelectedBackground
                : palette.tabBackground,
            border: Border(
              left: BorderSide(width: 1, color: palette.line),
              bottom: selected
                  ? BorderSide.none
                  : BorderSide(width: 1, color: palette.line),
            ),
          ),
          child: Center(
            child: Text(
              LocaleKeys.menuThisPc.tr,
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                    color: selected ? palette.tabSelectedText : palette.tabText,
                  ),
            ),
          ),
        ),
      );
    });
  }
}
