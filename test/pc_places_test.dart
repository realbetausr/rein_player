import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/features/playlist/models/playlist_item_type.dart';
import 'package:rein_player/utils/helpers/pc_places_helper.dart';

void main() {
  test('This PC roots are folders and include a filesystem root', () async {
    final roots = await RpPcPlaces.roots();

    expect(roots, isNotEmpty);
    expect(roots.every((p) => p.isDirectory), isTrue);
    expect(roots.every((p) => p.type == PlaylistItemType.DIRECTORY), isTrue);
    // every place that is listed must actually exist
    for (final place in roots) {
      expect(Directory(place.location).existsSync(), isTrue,
          reason: place.location);
    }

    if (Platform.isWindows) {
      expect(roots.any((p) => RegExp(r'^[A-Z]:\\$').hasMatch(p.location)), isTrue);
    } else {
      expect(roots.any((p) => p.location == '/'), isTrue);
    }
  });
}
