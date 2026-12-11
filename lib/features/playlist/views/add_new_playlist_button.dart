import 'package:material_ui/material_ui.dart';
import 'package:iconsax/iconsax.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';

import 'playlist_palette.dart';

class RpAddNewPlaylistButton extends StatelessWidget {
  const RpAddNewPlaylistButton({super.key});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: PlaylistController.to.showAddPlaylistModal,
      child: Obx(() {
        final palette = PlaylistPalette.current;
        return Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border(
              left: BorderSide(width: 1, color: palette.line),
              bottom: BorderSide(width: 1, color: palette.line),
            ),
          ),
          child: Center(
            child: Icon(
              Iconsax.add,
              size: 16,
              color: palette.text == PlaylistPalette.defaults.text
                  ? null
                  : palette.text,
            ),
          ),
        );
      }),
    );
  }
}
