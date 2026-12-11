/// One synced lyric line.
class LrcLine {
  const LrcLine(this.time, this.text);
  final Duration time;
  final String text;
}

/// Parser for `.lrc` synced lyrics.
///
/// Supports `[mm:ss]`, `[mm:ss.x]`, `[mm:ss.xx]`, `[mm:ss.xxx]` and
/// `[mm:ss:xx]` stamps, several stamps in front of one line, the `[offset:ms]`
/// tag and a leading UTF-8 BOM. Other tags (`[ar:]`, `[ti:]`, ...) and
/// word-level `<mm:ss.xx>` stamps are ignored.
class RpLrcParser {
  RpLrcParser._();

  static final RegExp _stamp = RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
  static final RegExp _offset = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]', caseSensitive: false);
  static final RegExp _wordStamp = RegExp(r'<\d{1,3}:\d{1,2}(?:[.:]\d{1,3})?>');

  static List<LrcLine> parse(String content) {
    if (content.startsWith('﻿')) content = content.substring(1);
    final lines = <LrcLine>[];
    var offsetMs = 0;

    for (final raw in content.split(RegExp(r'\r\n|\r|\n'))) {
      final line = raw.trim();
      if (line.isEmpty) continue;

      final off = _offset.firstMatch(line);
      if (off != null) {
        offsetMs = int.tryParse(off.group(1)!) ?? 0;
        continue;
      }

      final stamps = <Duration>[];
      var pos = 0;
      while (true) {
        final m = _stamp.matchAsPrefix(line, pos);
        if (m == null) break;
        final min = int.parse(m.group(1)!);
        final sec = int.parse(m.group(2)!);
        var ms = 0;
        final frac = m.group(3);
        if (frac != null) {
          // ".5" = 500 ms, ".50" = 500 ms, ".500" = 500 ms
          ms = int.parse(frac.padRight(3, '0'));
        }
        stamps.add(Duration(minutes: min, seconds: sec, milliseconds: ms));
        pos = m.end;
      }
      if (stamps.isEmpty) continue; // metadata tag or plain text

      final text = line.substring(pos).replaceAll(_wordStamp, '').trim();
      for (final s in stamps) {
        final t = s - Duration(milliseconds: offsetMs);
        lines.add(LrcLine(t.isNegative ? Duration.zero : t, text));
      }
    }

    // Stable sort (List.sort is not guaranteed stable).
    final indexed = lines.asMap().entries.toList()
      ..sort((a, b) {
        final c = a.value.time.compareTo(b.value.time);
        return c != 0 ? c : a.key.compareTo(b.key);
      });
    return [for (final e in indexed) e.value];
  }

  /// Index of the line active at [position], or -1 before the first line.
  static int indexAt(List<LrcLine> lines, Duration position) {
    var lo = 0, hi = lines.length - 1, ans = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].time <= position) {
        ans = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return ans;
  }
}
