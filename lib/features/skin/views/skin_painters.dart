import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../models/dsf_skin.dart';

final Paint _imagePaint = Paint()..filterQuality = FilterQuality.none;

/// Stretches a flat strip of the sprite sheet across a bar.
class SkinBackgroundPainter extends CustomPainter {
  SkinBackgroundPainter(this.sprite, this.source);

  final ui.Image sprite;
  final SkinRect source;

  @override
  void paint(Canvas canvas, Size size) {
    if (source.isEmpty) return;
    canvas.drawImageRect(sprite, source.toRect(), Offset.zero & size, _imagePaint);
  }

  @override
  bool shouldRepaint(SkinBackgroundPainter old) =>
      old.sprite != sprite || old.source != source;
}

/// Draws one state of a button. States are laid out side by side in the sprite
/// sheet: normal, hover, pressed - each one `source.width` apart.
class SkinSpritePainter extends CustomPainter {
  SkinSpritePainter({
    required this.sprite,
    required this.source,
    required this.state,
  });

  final ui.Image sprite;
  final SkinRect source;
  final int state;

  @override
  void paint(Canvas canvas, Size size) {
    if (source.isEmpty) return;
    final src = Rect.fromLTWH(
        source.left + state * source.width, source.top, source.width, source.height);
    canvas.drawImageRect(sprite, src, Offset.zero & size, _imagePaint);
  }

  @override
  bool shouldRepaint(SkinSpritePainter old) =>
      old.sprite != sprite || old.source != source || old.state != state;
}

/// Draws a PotPlayer slider: background line, filled part, and thumb.
class SkinSliderPainter extends CustomPainter {
  SkinSliderPainter({
    required this.sprite,
    required this.slider,
    required this.progress,
    required this.trackColor,
  });

  final ui.Image sprite;
  final SkinSlider slider;
  final double progress;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final img = slider.image;
    final thumb = slider.thumb;
    final midY = size.height / 2;

    // The skin's "back image" regions overlap transparent/black padding rather
    // than a visible line, so the unplayed track is drawn as a hairline.
    canvas.drawRect(
      Rect.fromLTWH(0, midY - 0.5, size.width, 1),
      Paint()..color = trackColor,
    );

    // Filled part. Wide images (volume) are clipped; narrow tiles (the seek
    // bar's 20px tile) are stretched from their centre columns.
    final filledWidth = size.width * p;
    if (filledWidth > 0 && !img.isEmpty) {
      final dst = Rect.fromLTWH(0, (size.height - img.height) / 2, filledWidth, img.height);
      if (img.width >= size.width) {
        canvas.save();
        canvas.clipRect(dst);
        canvas.drawImageRect(
          sprite,
          img.toRect(),
          Rect.fromLTWH(0, dst.top, size.width, img.height),
          _imagePaint,
        );
        canvas.restore();
      } else {
        final sliceW = img.width >= 4 ? 4.0 : img.width;
        final src = Rect.fromLTWH(
            img.left + (img.width - sliceW) / 2, img.top, sliceW, img.height);
        canvas.drawImageRect(sprite, src, dst, _imagePaint);
      }
    }

    // Thumb.
    if (!thumb.isEmpty) {
      final x = (size.width - thumb.width) * p;
      canvas.drawImageRect(
        sprite,
        thumb.toRect(),
        Rect.fromLTWH(x, (size.height - thumb.height) / 2, thumb.width, thumb.height),
        _imagePaint,
      );
    }
  }

  @override
  bool shouldRepaint(SkinSliderPainter old) =>
      old.sprite != sprite ||
      old.slider != slider ||
      old.progress != progress ||
      old.trackColor != trackColor;
}

/// A header strip whose left [capWidth] pixels (an icon) are drawn as-is while
/// the rest is stretched, so the icon isn't distorted on wide panels.
class SkinCappedStripPainter extends CustomPainter {
  SkinCappedStripPainter(this.sprite, this.source, {this.capWidth = 40});

  final ui.Image sprite;
  final SkinRect source;
  final double capWidth;

  @override
  void paint(Canvas canvas, Size size) {
    if (source.isEmpty) return;
    final cap = capWidth.clamp(0.0, source.width - 1).toDouble();
    canvas.drawImageRect(
      sprite,
      Rect.fromLTWH(source.left, source.top, cap, source.height),
      Rect.fromLTWH(0, 0, cap, size.height),
      _imagePaint,
    );
    canvas.drawImageRect(
      sprite,
      Rect.fromLTWH(source.left + cap, source.top, source.width - cap, source.height),
      Rect.fromLTWH(cap, 0, size.width - cap, size.height),
      _imagePaint,
    );
  }

  @override
  bool shouldRepaint(SkinCappedStripPainter old) =>
      old.sprite != sprite || old.source != source || old.capWidth != capWidth;
}
