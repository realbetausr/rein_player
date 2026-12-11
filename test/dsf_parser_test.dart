import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/skin/models/dsf_skin.dart';
import 'package:rein_player/features/skin/parser/dsf_parser.dart';

Uint8List _zip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, text) {
    archive.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
  });
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

// Mirrors the quirks of real PotPlayer skins: #include, comments, a BOM,
// missing separators between attributes, unquoted values and stray quotes.
const _videoSkin = '''﻿<?XML version='1.0' ?>
<Skin Version='2.1'>
  <MainSkinArea Image='Main.png' AlphaMode='1'>
    <Control>
      #include<Bottom.xml>
      <Static Align='Client' Contain='CMD_VIDEO_WINDOW' />
    </Control>
  </MainSkinArea>
  #include<Playlist.xml>
</Skin>''';

const _bottom = '''
<!-- Buttons -->
<Static Align='Bottom' Height='60' ImageLeft='0' ImageTop='30' ImageWidth='48' ImageHeight='60'>
  <Button CmdID='CMD_MEDIA_PLAY' Left='0' Width='48' Height='48' ImageLeft='50' ImageTop='0' HoriCenter='1' VertCenter='1' VertCenter='1'/>
  <Button CmdID='ID_OPEN_FILE' Cursor='HAND'Left='100' Width='48' Height='48' ImageLeft='50' ImageTop='100' HoriCenter='1' VertCenter='1' VisParentMinWidth='600'/>
  <Button CmdID='ID_AUDIO_MUTE' AutoVisible='1' Left='-220' Width='48' Height='48' ImageLeft='488' ImageTop='150' />
  <Slider CmdID='CMD_VOLUME_CTRL' Left='-170' VertCenter='1' Width='150' Height='12' ImageWidth='150' ImageHeight='12'
    ImageLeft='488' ImageTop='228' BackImageLeft='488' BackImageTop='240'
    ThumbWidth='12' ThumbHeight='12' ThumbImageLeft='488' ThumbImageTop='216'/>
</Static>
<Static Align='Bottom' Height='30' ImageLeft='0' ImageTop='0' ImageWidth='48' ImageHeight='30'>
  <Slider CmdID='CMD_TIMEBAR_CTRL' Left='10' Width='-120' Height='20' ImageWidth='20' ImageHeight='20'
    ImageLeft='537' ImageTop='224' ThumbWidth='20' ThumbHeight='20' ThumbImageLeft='537' ThumbImageTop='200'/>
  <Label CmdID='CMD_CURRENTTIME_MESSAGE' Left='-110' Top='7' Width='50' Height='12' FontSize='12' TextColor='0xcbd3da'/>
  <Label Text='/' Left='-62' Top='7' Width='10' Height='12' AutoVisible=1' />
</Static>
''';

const _playlist = '''
<PlaylistSkinArea Image='PlayList.png' AlphaMode='1'
  SelBkgndColorX='504' SelBkgndColorY='31' BkgndColor1X='518' BkgndColor1Y='48'
  CurTextColorX='518' CurTextColorY='81' TextColorX='518' TextColorY='98'
  AlbumTabX='0' AlbumTabY='133' AlbumTabW='70' AlbumTabH='30'
  AlbumTabTextX='518' AlbumTabTextY='146' AlbumTabSelTextX='518' AlbumTabSelTextY='130'>
  <Control>
    <Static Align='Top' Height='32' ImageLeft='0' ImageTop='219' ImageWidth='100' ImageHeight='32'>
      <Label Align='Left' Text='\$PLAYLIST_TITLE' ColorX='518' ColorY='64' />
      <Button CmdID='CMD_ATTACH_PLAYLIST' Left='-78' Top='0' Height='20' ImageLeft='432' ImageTop='197' Width='26' />
      <Button CmdID='ID_PLAYLIST_WINDOW' Left='-50' Top='0' Height='20' ImageLeft='472' ImageTop='423' Width='45' />
    </Static>
    <Static Align='Client' Contain='CMD_PLAYLIST_HOLDER'>
      <Static Align='Bottom' Height='55' ImageLeft='0' ImageTop='422' ImageWidth='100' ImageHeight='40'>
        <Button CmdID='CMD_PLAYLIST_TOP' Align='Left' Width='48' ImageLeft='472' ImageTop='219' ImageWidth='48' ImageHeight='32' />
        <Button CmdID='CMD_PLAYLIST_DEL' Align='Right' Width='48' ImageLeft='472' ImageTop='389' ImageWidth='48' ImageHeight='32' />
        <Button CmdID='CMD_PLAYLIST_ADD' Align='Right' Width='48' ImageLeft='472' ImageTop='355' ImageWidth='48' ImageHeight='32' />
      </Static>
      <Static Align='Bottom' Height='40' ImageLeft='0' ImageTop='422' ImageWidth='100' ImageHeight='40' />
    </Static>
  </Control>
</PlaylistSkinArea>
''';

Uint8List _skin({Map<String, String>? override}) => _zip({
      'VideoSkin.xml': _videoSkin,
      'Bottom.xml': _bottom,
      'Playlist.xml': _playlist,
      'PlayList.png': 'fake-png',
      'Main.png': 'fake-png',
      'Title.txt': 'Test Skin by Someone\n',
      ...?override,
    });

void main() {
  group('DsfParser', () {
    test('reads name, sprite and both bars', () {
      final skin = DsfParser.parse(_skin());
      expect(skin.name, 'Test Skin by Someone');
      expect(skin.spriteName, 'Main.png');
      expect(skin.controlsBar.height, 60);
      expect(skin.timelineBar.height, 30);
      expect(skin.controlsBar.background.top, 30);
    });

    test('tolerates malformed attributes', () {
      final bar = DsfParser.parse(_skin()).controlsBar;
      final open = bar.buttons.firstWhere((b) => b.cmdId == 'ID_OPEN_FILE');
      expect(open.placement.left, 100); // Cursor='HAND'Left='100'
      expect(open.placement.visParentMinWidth, 600);
      expect(open.source.left, 50);
      expect(open.source.top, 100);
    });

    test('parses AutoVisible, sliders and labels', () {
      final skin = DsfParser.parse(_skin());
      final mute =
          skin.controlsBar.buttons.firstWhere((b) => b.cmdId == 'ID_AUDIO_MUTE');
      expect(mute.autoVisible, 1);

      final vol = skin.controlsBar.sliders.single;
      expect(vol.image.top, 228);
      expect(vol.thumb.width, 12);

      expect(skin.timelineBar.sliders.single.cmdId, 'CMD_TIMEBAR_CTRL');
      expect(skin.timelineBar.labels.length, 2);
      expect(skin.timeTextColor, const Color(0xFFCBD3DA));
    });

    test('falls back to a name when Title.txt is absent', () {
      final skin = DsfParser.parse(
        _zip({'VideoSkin.xml': _videoSkin, 'Bottom.xml': _bottom, 'Main.png': 'x'}),
        fallbackName: 'fallback',
      );
      expect(skin.name, 'fallback');
    });

    test('parses the playlist section', () {
      final pl = DsfParser.parse(_skin()).playlist!;
      expect(pl.spriteName, 'PlayList.png');
      expect(pl.colorPoints['selBkgnd']!.x, 504);
      expect(pl.colorPoints['curText']!.y, 81);
      expect(pl.colorPoints['albumTabSelText']!.y, 130);
      // tab cells: centre of the normal cell and of the third (selected) cell
      expect(pl.tabNormal!.x, 35);
      expect(pl.tabSelected!.x, 175);
      expect(pl.headerHeight, 32);
      expect(pl.titleColorPoint!.x, 518);
      expect(pl.bottomHeight, 55);
      expect(pl.bottomBackground!.top, 422);
    });

    test('collects playlist buttons in file order, with their sprite rects', () {
      final pl = DsfParser.parse(_skin()).playlist!;
      expect(pl.buttons.map((b) => b.cmdId),
          ['ID_PLAYLIST_WINDOW', 'CMD_PLAYLIST_TOP', 'CMD_PLAYLIST_DEL', 'CMD_PLAYLIST_ADD']);
      final del = pl.buttons.firstWhere((b) => b.cmdId == 'CMD_PLAYLIST_DEL');
      expect(del.alignRight, isTrue);
      expect(del.source.top, 389);
      expect(del.source.height, 32); // taken from ImageHeight
      final close = pl.buttons.first;
      expect(close.source.width, 45);
      expect(close.source.height, 20);
    });

    test('a skin without a playlist section still parses', () {
      final skin = DsfParser.parse(_zip({
        'VideoSkin.xml': _videoSkin.replaceFirst('#include<Playlist.xml>', ''),
        'Bottom.xml': _bottom,
        'Main.png': 'x',
      }));
      expect(skin.playlist, isNull);
    });

    test('rejects non-zip data', () {
      expect(() => DsfParser.parse(Uint8List.fromList([1, 2, 3])),
          throwsA(isA<SkinFormatException>()));
    });

    test('rejects a skin without its sprite sheet', () {
      final bytes = _zip({'VideoSkin.xml': _videoSkin, 'Bottom.xml': _bottom});
      expect(() => DsfParser.parse(bytes), throwsA(isA<SkinFormatException>()));
    });
  });

  group('SkinPlacement', () {
    const parent = Size(1000, 60);

    test('centered with offset', () {
      const p = SkinPlacement(
          left: 50, width: 48, height: 48, horiCenter: true, vertCenter: true);
      final r = p.resolve(parent);
      expect(r.left, (1000 - 48) / 2 + 50);
      expect(r.top, 6);
    });

    test('negative left anchors to the right edge', () {
      const p = SkinPlacement(left: -170, width: 150, height: 12);
      expect(p.resolve(parent).left, 830);
    });

    test('negative width stretches to a right margin', () {
      const p = SkinPlacement(left: 10, width: -120, height: 20);
      final r = p.resolve(parent);
      expect(r.left, 10);
      expect(r.width, 870);
    });

    test('VisParentMinWidth hides in narrow parents', () {
      const p = SkinPlacement(visParentMinWidth: 700);
      expect(p.isVisibleIn(const Size(420, 60)), isFalse);
      expect(p.isVisibleIn(const Size(700, 60)), isTrue);
    });
  });
}
