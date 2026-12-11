import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:rein_player/features/playlist/models/playlist_item.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';

/// The top level of the "This PC" browser: common media folders plus the
/// drives / mount points of the machine.
class RpPcPlaces {
  RpPcPlaces._();

  static Future<List<PlaylistItem>> roots() async {
    final places = <PlaylistItem>[
      ...await _userFolders(),
      ...await _drives(),
    ];
    return places;
  }

  static PlaylistItem _place(String name, String location) => PlaylistItem(
        name: name,
        location: location,
        isDirectory: true,
        type: PlaylistItemType.DIRECTORY,
      );

  static String? get _home => Platform.isWindows
      ? Platform.environment['USERPROFILE']
      : Platform.environment['HOME'];

  /// Videos, Music, Downloads and Desktop, when they exist.
  static Future<List<PlaylistItem>> _userFolders() async {
    final home = _home;
    if (home == null || home.isEmpty) return const [];

    final candidates = <(String, String)>[
      (Platform.isMacOS ? 'Movies' : 'Videos', Platform.isMacOS ? 'Movies' : 'Videos'),
      ('Music', 'Music'),
      ('Downloads', 'Downloads'),
      ('Desktop', 'Desktop'),
    ];

    final found = <PlaylistItem>[];
    for (final (label, folder) in candidates) {
      final dir = path.join(home, folder);
      if (await Directory(dir).exists()) found.add(_place(label, dir));
    }
    return found;
  }

  static Future<List<PlaylistItem>> _drives() async {
    if (Platform.isWindows) return _windowsDrives();
    if (Platform.isMacOS) return _macVolumes();
    return _linuxMounts();
  }

  static Future<List<PlaylistItem>> _windowsDrives() async {
    final letters = List.generate(26, (i) => String.fromCharCode(65 + i));
    // A disconnected network drive can block; don't let it stall the list.
    final exists = await Future.wait(letters.map((l) => Directory('$l:\\')
        .exists()
        .timeout(const Duration(seconds: 1), onTimeout: () => false)));
    return [
      for (var i = 0; i < letters.length; i++)
        if (exists[i]) _place('${letters[i]}:\\', '${letters[i]}:\\'),
    ];
  }

  static Future<List<PlaylistItem>> _macVolumes() async {
    final drives = <PlaylistItem>[_place('Macintosh HD', '/')];
    for (final dir in await _subdirectories('/Volumes')) {
      // "/Volumes/Macintosh HD" is usually a link back to "/".
      try {
        if (await FileSystemEntity.isLink(dir.path) &&
            await Link(dir.path).resolveSymbolicLinks() == '/') {
          continue;
        }
      } catch (_) {}
      drives.add(_place(path.basename(dir.path), dir.path));
    }
    return drives;
  }

  static Future<List<PlaylistItem>> _linuxMounts() async {
    final user = Platform.environment['USER'] ?? '';
    final drives = <PlaylistItem>[_place('File System', '/')];
    for (final base in ['/media/$user', '/run/media/$user', '/mnt']) {
      for (final dir in await _subdirectories(base)) {
        drives.add(_place(path.basename(dir.path), dir.path));
      }
    }
    return drives;
  }

  static Future<List<Directory>> _subdirectories(String dirPath) async {
    try {
      final dir = Directory(dirPath);
      if (!await dir.exists()) return const [];
      final result = <Directory>[];
      await for (final entity in dir.list()) {
        if (entity is Directory) result.add(entity);
      }
      result.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
      return result;
    } catch (_) {
      return const [];
    }
  }
}
