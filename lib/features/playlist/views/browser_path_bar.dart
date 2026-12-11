import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playlist/controller/album_content_controller.dart';
import 'package:rein_player/utils/localization/locale_keys.dart';

import 'playlist_palette.dart';

/// Shows where the "This PC" browser currently is, with an "up" button.
class RpBrowserPathBar extends StatelessWidget {
  const RpBrowserPathBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final palette = PlaylistPalette.current;
      final content = AlbumContentController.to;
      final path = content.browserPath.value;
      final canGoUp = path != null;

      return Container(
        height: 38,
        padding: const EdgeInsets.only(left: 8),
        decoration: BoxDecoration(
          color: palette.tabSelectedBackground,
          border: Border(bottom: BorderSide(width: 1, color: palette.line)),
        ),
        child: Row(
          children: [
            // the computer icon jumps straight back to the top level
            InkWell(
              onTap: canGoUp ? () => content.browseTo(null) : null,
              mouseCursor: canGoUp
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              child: Icon(Icons.computer, size: 15, color: palette.iconText),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Tooltip(
                message: path ?? LocaleKeys.menuThisPc.tr,
                child: Text(
                  path ?? LocaleKeys.menuThisPc.tr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall!
                      .copyWith(color: palette.text),
                ),
              ),
            ),
            IconButton(
              iconSize: 16,
              visualDensity: VisualDensity.compact,
              mouseCursor: canGoUp
                  ? SystemMouseCursors.click
                  : SystemMouseCursors.basic,
              onPressed: canGoUp ? content.navigateBack : null,
              icon: Icon(
                Icons.arrow_upward,
                color: canGoUp ? palette.text : palette.text.withValues(alpha: 0.3),
              ),
            ),
          ],
        ),
      );
    });
  }
}
