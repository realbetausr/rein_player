import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:get/get.dart';
import 'package:rein_player/utils/constants/rp_extensions.dart';
import 'package:rein_player/utils/helpers/cover_art_reader.dart';
import 'package:rein_player/utils/helpers/lrc_parser.dart';

/// Per-media extras shown on the playback canvas: synced lyrics from a
/// sibling `.lrc` file and the embedded cover art of music files.
class MediaExtrasController extends GetxController {
  static MediaExtrasController get to => Get.find();

  final RxList<LrcLine> lyrics = <LrcLine>[].obs;
  final Rx<Uint8List?> coverArt = Rx<Uint8List?>(null);
  final RxBool isAudio = false.obs;

  /// Guards against a slow load finishing after the user skipped to the next
  /// track.
  int _token = 0;

  Future<void> loadFor(String mediaPath) async {
    final token = ++_token;
    clear(invalidate: false);

    final dot = mediaPath.lastIndexOf('.');
    final slash = mediaPath.lastIndexOf(RegExp(r'[\\/]'));
    final ext = dot > slash ? mediaPath.substring(dot).toLowerCase() : '';
    final audio = RpFileExtensions.audioExtensions.contains(ext);
    isAudio.value = audio;

    final lrc = await _findLrc(mediaPath);
    if (lrc != null) {
      try {
        final bytes = await lrc.readAsBytes();
        final text = _decode(bytes);
        final parsed = RpLrcParser.parse(text);
        if (token == _token) lyrics.assignAll(parsed);
      } catch (_) {}
    }

    if (audio) {
      final art = await RpCoverArtReader.read(mediaPath);
      if (token == _token) coverArt.value = art;
    }
  }

  void clear({bool invalidate = true}) {
    if (invalidate) _token++;
    lyrics.clear();
    coverArt.value = null;
    isAudio.value = false;
  }

  /// `<dir>/<same base name>.lrc`, extension matched case-insensitively.
  Future<File?> _findLrc(String mediaPath) async {
    try {
      final slash = mediaPath.lastIndexOf(RegExp(r'[\\/]'));
      final dir = slash >= 0 ? mediaPath.substring(0, slash + 1) : '';
      final name = mediaPath.substring(slash + 1);
      final dot = name.lastIndexOf('.');
      final base = dot > 0 ? name.substring(0, dot) : name;

      final direct = File('$dir$base.lrc');
      if (await direct.exists()) return direct;

      final folder = Directory(dir.isEmpty ? '.' : dir);
      final want = '$base.lrc'.toLowerCase();
      await for (final e in folder.list(followLinks: false)) {
        if (e is! File) continue;
        final n = e.path.substring(e.path.lastIndexOf(RegExp(r'[\\/]')) + 1);
        if (n.toLowerCase() == want) return e;
      }
    } catch (_) {}
    return null;
  }

  static String _decode(Uint8List b) {
    if (b.length >= 2 && b[0] == 0xFF && b[1] == 0xFE) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < b.length; i += 2) b[i] | (b[i + 1] << 8)
      ]);
    }
    if (b.length >= 2 && b[0] == 0xFE && b[1] == 0xFF) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < b.length; i += 2) (b[i] << 8) | b[i + 1]
      ]);
    }
    try {
      return const Utf8Decoder(allowMalformed: false).convert(b);
    } catch (_) {
      return String.fromCharCodes(b); // Latin-1 fallback
    }
  }
}
