import 'package:flutter_test/flutter_test.dart';
import 'package:rein_player/utils/helpers/lrc_parser.dart';

void main() {
  test('parses stamps, multi-stamps, offset and ignores metadata', () {
    final l = RpLrcParser.parse('﻿[ti:Song]\n[offset:500]\n'
        '[00:10.50]Hello\n[00:05.5][00:20]Chorus <00:05.60>word\n[bad]\nplain');
    expect(l.map((e) => e.text), ['Chorus word', 'Hello', 'Chorus']);
    expect(l[0].time, const Duration(seconds: 5));
    expect(l[1].time, const Duration(seconds: 10));
    expect(l[2].time, const Duration(milliseconds: 19500));
  });

  test('indexAt', () {
    final l = RpLrcParser.parse('[00:01.00]a\n[00:03.00]b');
    expect(RpLrcParser.indexAt(l, Duration.zero), -1);
    expect(RpLrcParser.indexAt(l, const Duration(seconds: 2)), 0);
    expect(RpLrcParser.indexAt(l, const Duration(seconds: 9)), 1);
  });
}
