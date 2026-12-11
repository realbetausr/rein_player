import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:rein_player/features/playback/controller/controls_controller.dart';
import 'package:rein_player/features/playback/controller/seek_preview_controller.dart';
import 'package:rein_player/features/playback/controller/video_and_controls_controller.dart';
import 'package:rein_player/features/playback/controller/volume_controller.dart';
import 'package:rein_player/features/player_frame/controller/navigation_context_controller.dart';
import 'package:rein_player/features/playlist/controller/playlist_controller.dart';

import '../controller/skin_controller.dart';
import '../models/dsf_skin.dart';
import 'skin_painters.dart';

/// Commands that are always shown, regardless of `VisParentMinWidth`, because
/// ReinPlayer's minimum window (420px) would otherwise hide the only way to
/// open a file or the playlist. Both still fit next to the transport buttons.
const _alwaysVisible = {'ID_OPEN_FILE', 'ID_PLAYLIST_WINDOW'};

/// Replacement for `RpControls` when a PotPlayer skin is active.
class SkinControls extends StatelessWidget {
  const SkinControls({super.key, required this.loaded});

  final LoadedSkin loaded;

  @override
  Widget build(BuildContext context) {
    final skin = loaded.skin;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SkinBarView(loaded: loaded, bar: skin.timelineBar),
        _SkinBarView(loaded: loaded, bar: skin.controlsBar),
      ],
    );
  }
}

class _SkinBarView extends StatelessWidget {
  const _SkinBarView({required this.loaded, required this.bar});

  final LoadedSkin loaded;
  final SkinBar bar;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: bar.height,
      width: double.infinity,
      child: LayoutBuilder(builder: (context, constraints) {
        final size = Size(constraints.maxWidth, bar.height);
        final children = <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: SkinBackgroundPainter(loaded.sprite, bar.background),
            ),
          ),
        ];

        const _volumeGroupMinWidth = 780.0; // raise this if it still overlaps, lower it to show the bar sooner

        for (final b in bar.buttons) {
          final isMute = b.cmdId == 'ID_AUDIO_MUTE';
          if (isMute) {
            if (size.width < _volumeGroupMinWidth) continue;
          } else if (!_alwaysVisible.contains(b.cmdId) &&
              !b.placement.isVisibleIn(size)) {
            continue;
          }
          final child = _buildButton(b);
          if (child == null) continue; // command ReinPlayer doesn't support
          children.add(_positioned(b.placement, size, child));
        }

        for (final s in bar.sliders) {
          if (!s.placement.isVisibleIn(size)) continue;
          if (s.cmdId == 'CMD_VOLUME_CTRL' && size.width < _volumeGroupMinWidth) continue;
          final Widget? child = switch (s.cmdId) {
            'CMD_TIMEBAR_CTRL' => _SkinTimeSlider(loaded: loaded, slider: s),
            'CMD_VOLUME_CTRL' => _SkinVolumeSlider(loaded: loaded, slider: s),
            _ => null,
          };
          if (child != null) children.add(_positioned(s.placement, size, child));
        }

        for (final l in bar.labels) {
          final child = _buildLabel(l, loaded.skin);
          if (child != null) children.add(_positioned(l.placement, size, child));
        }

        return Stack(clipBehavior: Clip.hardEdge, children: children);
      }),
    );
  }

  Widget _positioned(SkinPlacement placement, Size parent, Widget child) {
    final r = placement.resolve(parent);
    return Positioned(
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: child,
    );
  }

  /// Maps a PotPlayer command to a ReinPlayer action. Returns `null` for
  /// commands ReinPlayer has no equivalent for (capture, shuffle, repeat...).
  Widget? _buildButton(SkinButton b) {
    Widget button(VoidCallback onTap) =>
        SkinSpriteButton(sprite: loaded.sprite, source: b.source, onTap: onTap);

    switch (b.cmdId) {
      case 'CMD_MEDIA_PLAY':
        return Obx(() => VideoAndControlController.to.isVideoPlaying.value
            ? const SizedBox.shrink()
            : button(ControlsController.to.play));
      case 'CMD_MEDIA_PAUSE':
        return Obx(() => VideoAndControlController.to.isVideoPlaying.value
            ? button(ControlsController.to.pause)
            : const SizedBox.shrink());
      case 'CMD_MEDIA_CLOSE':
        return button(ControlsController.to.stop);
      case 'ID_PROCESS_PREV':
        return button(ControlsController.to.goPreviousItemInPlaylist);
      case 'ID_PROCESS_NEXT':
        return button(ControlsController.to.goNextItemInPlaylist);
      case 'ID_OPEN_FILE':
        return button(ControlsController.to.open);
      case 'ID_PLAYLIST_WINDOW':
        return button(() {
          PlaylistController.to.togglePlaylistWindow();
          if (PlaylistController.to.isPlaylistWindowOpened.value) {
            NavigationContextController.to.switchToPlaylist();
          }
        });
      case 'ID_AUDIO_MUTE':
        // AutoVisible: -1 = "not muted" variant, 1 = "muted" variant.
        return Obx(() {
          final muted = VolumeController.to.isVideoOnMute();
          final show = (b.autoVisible == 1) == muted;
          return show
              ? button(VolumeController.to.toggleVolumeMuteState)
              : const SizedBox.shrink();
        });
    }
    return null;
  }

  Widget? _buildLabel(SkinLabel l, DsfSkin skin) {
    final style = TextStyle(
      color: l.color,
      fontSize: l.fontSize,
      height: 1,
      decoration: TextDecoration.none,
    );
    Widget fit(Widget text, Alignment alignment) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: alignment,
          child: text,
        );

    switch (l.cmdId) {
      case 'CMD_CURRENTTIME_MESSAGE':
        return fit(
          Obx(() => Text(ControlsController.to.getFormattedTimeWatched(),
              style: style)),
          Alignment.centerRight,
        );
      case 'CMD_TOTALTIME_MESSAGE':
        return fit(
          Obx(() => Text(ControlsController.to.getFormattedTotalDuration(),
              style: style)),
          Alignment.centerLeft,
        );
    }
    if (l.cmdId == null && l.text != null) {
      return fit(Text(l.text!, style: style), Alignment.center);
    }
    return null;
  }
}

/// A sprite-sheet button with normal / hover / pressed states.
class SkinSpriteButton extends StatefulWidget {
  const SkinSpriteButton({
    super.key,
    required this.sprite,
    required this.source,
    required this.onTap,
  });

  final ui.Image sprite;
  final SkinRect source;
  final VoidCallback onTap;

  @override
  State<SkinSpriteButton> createState() => _SkinSpriteButtonState();
}

class _SkinSpriteButtonState extends State<SkinSpriteButton> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final state = _pressed ? 2 : (_hover ? 1 : 0);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: CustomPaint(
          painter: SkinSpritePainter(
            sprite: widget.sprite,
            source: widget.source,
            state: state,
          ),
        ),
      ),
    );
  }
}

class _SkinTimeSlider extends StatefulWidget {
  const _SkinTimeSlider({required this.loaded, required this.slider});

  final LoadedSkin loaded;
  final SkinSlider slider;

  @override
  State<_SkinTimeSlider> createState() => _SkinTimeSliderState();
}

class _SkinTimeSliderState extends State<_SkinTimeSlider> {
  final GlobalKey _key = GlobalKey();

  LoadedSkin get loaded => widget.loaded;
  SkinSlider get slider => widget.slider;

  RenderBox? get _box => _key.currentContext?.findRenderObject() as RenderBox?;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onHover: (event) {
        final box = _box;
        if (box == null || box.size.width <= 0) return;
        SeekPreviewController.to.updatePreviewPosition(
          position: event.localPosition,
          progress: (event.localPosition.dx / box.size.width).clamp(0.0, 1.0),
          progressBarBox: box,
        );
      },
      onExit: (_) => SeekPreviewController.to.hidePreview(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (details) {
          final box = _box;
          if (box == null) return;
          ControlsController.to.videoOnPanUpdate(box, details);
          SeekPreviewController.to.hidePreview();
        },
        onPanEnd: (_) => ControlsController.to.videoOnPanEnd(),
        onTapDown: (details) async {
          final box = _box;
          if (box == null) return;
          await ControlsController.to.videoOnTapDown(box, details);
          SeekPreviewController.to.hidePreview();
        },
        child: Obx(
          () => CustomPaint(
            key: _key,
            painter: SkinSliderPainter(
              sprite: loaded.sprite,
              slider: slider,
              progress: ControlsController.to.currentVideoProgress.value,
              trackColor: loaded.skin.timeTextColor.withValues(alpha: 0.25),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkinVolumeSlider extends StatefulWidget {
  const _SkinVolumeSlider({required this.loaded, required this.slider});

  final LoadedSkin loaded;
  final SkinSlider slider;

  @override
  State<_SkinVolumeSlider> createState() => _SkinVolumeSliderState();
}

class _SkinVolumeSliderState extends State<_SkinVolumeSlider> {
  final GlobalKey _key = GlobalKey();

  LoadedSkin get loaded => widget.loaded;
  SkinSlider get slider => widget.slider;

  void _setFromDx(double dx) {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || box.size.width <= 0) return;
    VolumeController.to.updateVolume((dx / box.size.width).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _setFromDx(d.localPosition.dx),
      onPanUpdate: (d) => _setFromDx(d.localPosition.dx),
      child: Obx(
        () => CustomPaint(
          key: _key,
          painter: SkinSliderPainter(
            sprite: loaded.sprite,
            slider: slider,
            progress: VolumeController.to.currentVolume.value.clamp(0.0, 1.0),
            trackColor: loaded.skin.timeTextColor.withValues(alpha: 0.25),
          ),
        ),
      ),
    );
  }
}
