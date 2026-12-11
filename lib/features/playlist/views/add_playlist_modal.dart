import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';
import 'package:rein_player/utils/constants/rp_colors.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import 'package:rein_player/utils/constants/rp_sizes.dart';
import 'package:rein_player/common/widgets/rp_dialog_colors.dart';



class RpAddPlaylistModal extends StatelessWidget {
  const RpAddPlaylistModal({super.key});

  @override
  Widget build(BuildContext context) {
    return RpDialogTheme(builder: (context) => Dialog(
      backgroundColor: RpDialogColors.surfaceGrey,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Container(
        width: 400,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// title and close
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                 Text(
                  LocaleKeys.playlistAddNewPlaylist.tr,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                IconButton(
                  icon: Icon(Icons.close, color: RpDialogColors.text),
                  onPressed: () {
                    // close first, so clearing the form can never keep the dialog open
                    Navigator.of(context).pop();
                    PlaylistController.to.clearForm();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),

            /// Playlist Name Field
            GestureDetector(
              onTap: () {
                PlaylistController.to.playlistNameFocusNode.requestFocus();
              },
              child: SizedBox(
                height: RpSizes.textInputSize,
                child: TextField(
                  controller: PlaylistController.to.playlistNameController,
                  style: TextStyle(color: RpDialogColors.text, fontSize: 16, fontWeight: FontWeight.normal),
                  focusNode: PlaylistController.to.playlistNameFocusNode,
                  decoration: InputDecoration(
                    labelText: LocaleKeys.playlistName.tr,
                    labelStyle: TextStyle(color: RpDialogColors.hintText, fontSize: 12),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: RpDialogColors.dim),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: RpDialogColors.text),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            /// Folder Selection
            Row(
              children: [
                Expanded(
                  child: Obx(() => Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: RpDialogColors.dim),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      PlaylistController.to.selectedFolderPath.value.isEmpty
                          ? LocaleKeys.playlistNoFolderSelected.tr
                          : PlaylistController.to.selectedFolderPath.value,
                      style: Theme.of(context).textTheme.labelMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  )),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: PlaylistController.to.pickFolder,
                  icon: const Icon(Icons.folder_open),
                  label: Text(LocaleKeys.playlistBrowse.tr),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RpDialogColors.control,
                    textStyle: const TextStyle(fontSize: 12)
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            /// Action Buttons
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () {
                    // close first, so clearing the form can never keep the dialog open
                    Navigator.of(context).pop();
                    PlaylistController.to.clearForm();
                  },
                  child: Text(
                    LocaleKeys.cancel.tr,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: PlaylistController.to.createNewPlaylist,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: RpDialogColors.accent,
                  ),
                  child: Text(LocaleKeys.playlistCreatePlaylist.tr, style: Theme.of(context).textTheme.labelLarge!.copyWith(color: Colors.black),),
                ),
              ],
            ),
          ],
        ),
      ),
    ));
  }
}
