import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';

import '../models/dsf_skin.dart';

/// Parses PotPlayer `.dsf` skins (a zip of sprite sheets plus XML-like layout
/// files).
///
/// PotPlayer's "XML" is not valid XML - it has `#include<...>` directives,
/// unquoted values (`Margin=-1`), missing separators between attributes
/// (`Cursor='HAND'Left='210'`) and stray quotes (`AutoVisible=1'`). So instead
/// of an XML parser this uses a tolerant tag/attribute scanner.
class DsfParser {
  DsfParser._();

  static final RegExp _include = RegExp(r'#include\s*<([^>]+)>');
  static final RegExp _comment = RegExp(r'<!--[\s\S]*?-->');
  static final RegExp _tag = RegExp(r'<(/?)(\w+)([^<>]*)>');
  static final RegExp _attr = RegExp(
      r"""(\w+)\s*=\s*(?:'([^']*)'|"([^"]*)"|([^\s'"<>/]+))""");

  static DsfSkin parse(Uint8List bytes, {String? fallbackName}) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw SkinFormatException('Not a valid .dsf (zip) archive.');
    }

    // Case-insensitive lookup by base file name.
    final files = <String, Uint8List>{};
    for (final f in archive) {
      if (!f.isFile) continue;
      final base = f.name.split(RegExp(r'[\\/]')).last.toLowerCase();
      files[base] = Uint8List.fromList(f.readBytes() ?? const <int>[]);
    }

    final entry = _findEntryFile(files);
    if (entry == null) {
      throw SkinFormatException('No skin definition (e.g. VideoSkin.xml) found.');
    }

    final text = _expandIncludes(_decode(files[entry]!), files, 0)
        .replaceAll(_comment, '');

    String? spriteName;
    String? logoName;
    final bars = <_BarBuilder>[];
    SkinRect? titleBg;
    Color timeColor = const Color(0xFFCBD3DA);

    // Stack of open <Static> blocks; each is a bar builder or null.
    final stack = <_BarBuilder?>[];

    for (final m in _tag.allMatches(text)) {
      final closing = m.group(1) == '/';
      final name = m.group(2)!;
      final rawAttrs = m.group(3)!;
      final selfClosing = rawAttrs.trimRight().endsWith('/');

      if (closing) {
        if (name == 'Static' && stack.isNotEmpty) stack.removeLast();
        continue;
      }

      final a = _attrs(rawAttrs);

      switch (name) {
        case 'MainSkinArea':
          spriteName ??= a['image'];
        case 'Image':
          if (a['islogo'] == '1' && a['image'] != null) logoName ??= a['image'];
        case 'Static':
          _BarBuilder? newBar;
          final isBottom = a['align']?.toLowerCase() == 'bottom' && a['state'] == null;
          if (isBottom && !selfClosing && bars.length < 2) {
            newBar = _BarBuilder(
              height: _d(a['height'], 0),
              background: _rect(a, 'imageleft', 'imagetop', 'imagewidth', 'imageheight'),
            );
            bars.add(newBar);
          } else if (a['istitlebar'] == '1') {
            titleBg ??=
                _rect(a, 'imageleft', 'imagetop', 'imagewidth', 'imageheight');
          }
          if (!selfClosing) stack.add(newBar);
        case 'Button':
          final barBtn = stack.isEmpty ? null : stack.last;
          final cmdBtn = a['cmdid'];
          if (barBtn != null && cmdBtn != null) {
            barBtn.buttons.add(SkinButton(
              cmdId: cmdBtn,
              altCmdId: a['altcmdid'],
              tooltip: a['tooltip'],
              placement: _placement(a),
              source: _rect(a, 'imageleft', 'imagetop', 'width', 'height'),
              autoVisible: a['autovisible'] == null
                  ? null
                  : int.tryParse(a['autovisible']!),
            ));
          }
        case 'Slider':
          final barSld = stack.isEmpty ? null : stack.last;
          final cmdSld = a['cmdid'];
          if (barSld != null && cmdSld != null) {
            barSld.sliders.add(SkinSlider(
              cmdId: cmdSld,
              placement: _placement(a),
              image: _rect(a, 'imageleft', 'imagetop', 'imagewidth', 'imageheight'),
              backImage: _rect(
                  a, 'backimageleft', 'backimagetop', 'imagewidth', 'imageheight'),
              thumb: _rect(a, 'thumbimageleft', 'thumbimagetop', 'thumbwidth',
                  'thumbheight'),
            ));
          }
        case 'Label':
          final barLbl = stack.isEmpty ? null : stack.last;
          if (barLbl != null && (a['cmdid'] != null || a['text'] != null)) {
            final color = _color(a['textcolor']);
            if (color != null && a['cmdid'] == 'CMD_CURRENTTIME_MESSAGE') {
              timeColor = color;
            }
            barLbl.labels.add(SkinLabel(
              cmdId: a['cmdid'],
              text: a['text'],
              placement: _placement(a),
              fontSize: _d(a['fontsize'], 12),
              color: color ?? timeColor,
            ));
          }
      }
    }

    if (spriteName == null || !files.containsKey(spriteName.toLowerCase())) {
      throw SkinFormatException('Skin sprite sheet (Main.png) is missing.');
    }
    if (bars.length < 2) {
      throw SkinFormatException('Skin has no bottom control bars.');
    }

    // PotPlayer defines the 60px control strip and the 30px time strip; sort
    // by height so the order in the file doesn't matter.
    bars.sort((x, y) => y.height.compareTo(x.height));
    final controls = bars[0].build(SkinBarRole.controls);
    final timeline = bars[1].build(SkinBarRole.timeline);

    final playlist = _parsePlaylist(text, files);

    var skinName = fallbackName ?? 'Imported skin';
    final title = files['title.txt'];
    if (title != null) {
      final first = _decode(title).trim().split(RegExp(r'[\r\n]')).first.trim();
      if (first.isNotEmpty) skinName = first;
    }

    return DsfSkin(
      name: skinName,
      spriteName: spriteName,
      spriteBytes: files[spriteName.toLowerCase()]!,
      logoBytes: logoName == null ? null : files[logoName.toLowerCase()],
      controlsBar: controls,
      timelineBar: timeline,
      titleBarBackground: titleBg,
      timeTextColor: timeColor,
      playlist: playlist,
      playlistSpriteBytes:
          playlist == null ? null : files[playlist.spriteName.toLowerCase()],
    );
  }

  // --------------------------------------------------------------- playlist

  static const _colorAttrs = {
    'selBkgnd': 'SelBkgndColor',
    'frame': 'FrameColor',
    'bkgnd1': 'BkgndColor1',
    'bkgnd2': 'BkgndColor2',
    'curText': 'CurTextColor',
    'selText': 'SelTextColor',
    'text': 'TextColor',
    'playedText': 'PlayedTextColor',
    'line': 'LineColor',
  };

  static const _playlistCommands = {
    'CMD_PLAYLIST_TOP',
    'CMD_PLAYLIST_UP',
    'CMD_PLAYLIST_DOWN',
    'CMD_PLAYLIST_BOTTOM',
    'CMD_PLAYLIST_ADD',
    'CMD_PLAYLIST_DEL',
    'ID_PLAYLIST_WINDOW',
  };

  /// Parses `<PlaylistSkinArea>`; `null` when the skin has none (the player
  /// then keeps its default playlist look).
  static PlaylistSkinSpec? _parsePlaylist(
      String text, Map<String, Uint8List> files) {
    final start = text.indexOf('<PlaylistSkinArea');
    if (start < 0) return null;
    final end = text.indexOf('</PlaylistSkinArea>', start);
    final section = text.substring(start, end < 0 ? text.length : end);

    String? sprite;
    final points = <String, SkinPoint>{};
    SkinPoint? tabNormal;
    SkinPoint? tabSelected;
    double headerHeight = 32;
    SkinRect? headerBg;
    SkinPoint? titlePoint;
    double bottomHeight = 55;
    SkinRect? bottomBg;
    var sawBottom = false;
    final buttons = <PlaylistButtonSpec>[];
    final seen = <String>{};

    // Role of each open <Static>: 'header', 'bottom' or null.
    final stack = <String?>[];

    SkinPoint? pointOf(Map<String, String> a, String xKey, String yKey) {
      final x = int.tryParse(a[xKey.toLowerCase()] ?? '');
      final y = int.tryParse(a[yKey.toLowerCase()] ?? '');
      return (x == null || y == null) ? null : SkinPoint(x, y);
    }

    for (final m in _tag.allMatches(section)) {
      final closing = m.group(1) == '/';
      final name = m.group(2)!;
      final raw = m.group(3)!;
      final selfClosing = raw.trimRight().endsWith('/');

      if (closing) {
        if (name == 'Static' && stack.isNotEmpty) stack.removeLast();
        continue;
      }
      final a = _attrs(raw);

      switch (name) {
        case 'PlaylistSkinArea':
          sprite = a['image'];
          _colorAttrs.forEach((key, attr) {
            final pt = pointOf(a, '${attr}X', '${attr}Y');
            if (pt != null) points[key] = pt;
          });
          // Tab text colors use their own attribute names.
          final tabText = pointOf(a, 'AlbumTabTextX', 'AlbumTabTextY');
          final tabSelText = pointOf(a, 'AlbumTabSelTextX', 'AlbumTabSelTextY');
          if (tabText != null) points['albumTabText'] = tabText;
          if (tabSelText != null) points['albumTabSelText'] = tabSelText;

          // Tab sprite cells: [normal][hover][selected][...], each tabW wide.
          final tx = _d(a['albumtabx'], -1), ty = _d(a['albumtaby'], -1);
          final tw = _d(a['albumtabw'], 0), th = _d(a['albumtabh'], 0);
          if (tx >= 0 && ty >= 0 && tw > 0 && th > 0) {
            tabNormal = SkinPoint((tx + tw / 2).round(), (ty + th / 2).round());
            tabSelected =
                SkinPoint((tx + tw * 2 + tw / 2).round(), (ty + th / 2).round());
          }
        case 'Static':
          String? role;
          final align = a['align']?.toLowerCase();
          if (align == 'top' && headerBg == null) {
            role = 'header';
            headerHeight = _d(a['height'], headerHeight);
            headerBg = _rect(a, 'imageleft', 'imagetop', 'imagewidth', 'imageheight');
          } else if (align == 'bottom' && !sawBottom) {
            sawBottom = true;
            role = 'bottom';
            bottomHeight = _d(a['height'], bottomHeight);
            bottomBg = _rect(a, 'imageleft', 'imagetop', 'imagewidth', 'imageheight');
          }
          if (!selfClosing) stack.add(role);
        case 'Label':
          if (stack.isNotEmpty && stack.last == 'header') {
            titlePoint ??= pointOf(a, 'ColorX', 'ColorY');
          }
        case 'Button':
          final cmd = a['cmdid'];
          if (cmd != null && _playlistCommands.contains(cmd) && seen.add(cmd)) {
            buttons.add(PlaylistButtonSpec(
              cmdId: cmd,
              alignRight: a['align']?.toLowerCase() == 'right' ||
                  (_d(a['left'], 0) < 0),
              source: SkinRect(
                _d(a['imageleft'], 0),
                _d(a['imagetop'], 0),
                _d(a['width'], _d(a['imagewidth'], 0)),
                _d(a['height'], _d(a['imageheight'], 20)),
              ),
            ));
          }
      }
    }

    if (sprite == null || !files.containsKey(sprite.toLowerCase())) return null;

    return PlaylistSkinSpec(
      spriteName: sprite,
      colorPoints: points,
      tabNormal: tabNormal,
      tabSelected: tabSelected,
      headerHeight: headerHeight,
      headerBackground: headerBg,
      titleColorPoint: titlePoint,
      bottomHeight: bottomHeight,
      bottomBackground: bottomBg,
      buttons: List.unmodifiable(buttons),
    );
  }

  // ---------------------------------------------------------------- helpers

  static String? _findEntryFile(Map<String, Uint8List> files) {
    if (files.containsKey('videoskin.xml')) return 'videoskin.xml';
    for (final e in files.entries) {
      if (e.key.endsWith('.xml') && _decode(e.value).contains('<Skin')) {
        return e.key;
      }
    }
    return null;
  }

  static String _decode(Uint8List data) {
    var s = utf8.decode(data, allowMalformed: true);
    if (s.isNotEmpty && s.codeUnitAt(0) == 0xFEFF) s = s.substring(1);
    return s;
  }

  static String _expandIncludes(
      String text, Map<String, Uint8List> files, int depth) {
    if (depth > 8) return text;
    return text.replaceAllMapped(_include, (m) {
      final data = files[m.group(1)!.trim().toLowerCase()];
      if (data == null) return '';
      return _expandIncludes(_decode(data), files, depth + 1);
    });
  }

  /// Attribute names are lower-cased; values keep their case.
  static Map<String, String> _attrs(String raw) {
    final out = <String, String>{};
    for (final m in _attr.allMatches(raw)) {
      out.putIfAbsent(
          m.group(1)!.toLowerCase(), () => m.group(2) ?? m.group(3) ?? m.group(4) ?? '');
    }
    return out;
  }

  static double _d(String? v, double fallback) =>
      v == null ? fallback : (double.tryParse(v.trim()) ?? fallback);

  static SkinRect _rect(
      Map<String, String> a, String l, String t, String w, String h) {
    return SkinRect(_d(a[l], 0), _d(a[t], 0), _d(a[w], 0), _d(a[h], 0));
  }

  static SkinPlacement _placement(Map<String, String> a) {
    return SkinPlacement(
      left: _d(a['left'], 0),
      top: _d(a['top'], 0),
      width: _d(a['width'], 0),
      height: _d(a['height'], 0),
      horiCenter: a['horicenter'] == '1',
      vertCenter: a['vertcenter'] == '1',
      visParentMinWidth: _d(a['visparentminwidth'], 0),
    );
  }

  static Color? _color(String? v) {
    if (v == null) return null;
    final n = int.tryParse(v.trim());
    return n == null ? null : Color(0xFF000000 | (n & 0xFFFFFF));
  }
}

class _BarBuilder {
  _BarBuilder({required this.height, required this.background});

  final double height;
  final SkinRect background;
  final List<SkinButton> buttons = [];
  final List<SkinSlider> sliders = [];
  final List<SkinLabel> labels = [];

  SkinBar build(SkinBarRole role) => SkinBar(
        role: role,
        height: height,
        background: background,
        buttons: List.unmodifiable(buttons),
        sliders: List.unmodifiable(sliders),
        labels: List.unmodifiable(labels),
      );
}
