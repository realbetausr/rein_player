import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/lyrics/controller/media_extras_controller.dart';
import 'package:rein_player/features/playback/controller/controls_controller.dart';
import 'package:rein_player/utils/helpers/lrc_parser.dart';

/// Cover art (music files) and synced lyrics (when a same-named `.lrc` exists),
/// drawn over the video canvas. Ignores pointer events so clicks, double
/// clicks and the context menu keep working underneath.
class RpMediaExtrasOverlay extends StatelessWidget {
  const RpMediaExtrasOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final extras = MediaExtrasController.to;
    return IgnorePointer(
      child: Obx(() {
        final cover = extras.coverArt.value;
        final hasLyrics = extras.lyrics.isNotEmpty;
        if (cover == null && !hasLyrics) return const SizedBox.shrink();

        return Stack(
          fit: StackFit.expand,
          children: [
            if (cover != null)
              ColoredBox(
                color: Colors.black,
                child: Image.memory(
                  cover,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            if (hasLyrics) _LyricsView(darkBackdrop: cover != null || extras.isAudio.value),
          ],
        );
      }),
    );
  }
}

class _LyricsView extends StatelessWidget {
  const _LyricsView({required this.darkBackdrop});
  final bool darkBackdrop;

  @override
  Widget build(BuildContext context) {
    final lines = MediaExtrasController.to.lyrics;
    return Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.transparent,
              Colors.black.withOpacity(darkBackdrop ? 0.75 : 0.55),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 20),
          child: Obx(() {
            final pos = ControlsController.to.videoPosition.value ?? Duration.zero;
            final i = RpLrcParser.indexAt(lines, pos);
            String at(int k) => (k >= 0 && k < lines.length) ? lines[k].text : '';

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _line(at(i - 1), 14, 0.5, false),
                const SizedBox(height: 6),
                _line(i < 0 ? '' : at(i), 20, 1.0, true),
                const SizedBox(height: 6),
                _line(at(i + 1), 14, 0.5, false),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _line(String text, double size, double opacity, bool bold) {
    return Text(
      text.isEmpty ? ' ' : text,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: Colors.white.withOpacity(opacity),
        fontSize: size,
        height: 1.25,
        fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
        shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
      ),
    );
  }
}
