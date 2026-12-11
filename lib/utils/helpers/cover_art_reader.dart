import 'dart:io';
import 'dart:typed_data';

/// Reads the embedded cover picture of an audio file without extra packages.
///
/// Supports ID3v2.2/2.3/2.4 (mp3 and others that carry ID3), FLAC
/// PICTURE blocks and MP4/M4A `covr` atoms. Returns null when nothing is
/// found or the file cannot be read. Never throws.
class RpCoverArtReader {
  RpCoverArtReader._();

  static const int _maxTag = 24 * 1024 * 1024;

  static Future<Uint8List?> read(String path) async {
    RandomAccessFile? f;
    try {
      f = await File(path).open();
      final head = await f.read(12);
      if (head.length < 8) return null;

      if (head[0] == 0x49 && head[1] == 0x44 && head[2] == 0x33) {
        // ignore: unawaited_return_in_try_block
        return _id3(f, head);
      }
      if (head[0] == 0x66 && head[1] == 0x4C && head[2] == 0x61 && head[3] == 0x43) {
        return await _flac(f);
      }
      if (head[4] == 0x66 && head[5] == 0x74 && head[6] == 0x79 && head[7] == 0x70) {
        return await _mp4(f);
      }
    } catch (_) {
      // fall through
    } finally {
      try {
        await f?.close();
      } catch (_) {}
    }
    return null;
  }

  // ---------------------------------------------------------------- ID3v2

  static int _synchsafe(List<int> b, int o) =>
      ((b[o] & 0x7F) << 21) | ((b[o + 1] & 0x7F) << 14) | ((b[o + 2] & 0x7F) << 7) | (b[o + 3] & 0x7F);

  static int _be32(List<int> b, int o) =>
      (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  static Future<Uint8List?> _id3(RandomAccessFile f, Uint8List head) async {
    // header: "ID3" ver rev flags size(4)
    if (head.length < 10) return null;
    final header = head;
    final version = header[3];
    final flags = header[5];
    final size = _synchsafe(header, 6);
    if (size <= 0 || size > _maxTag || version < 2 || version > 4) return null;

    await f.setPosition(10);
    final tag = await f.read(size);
    var pos = 0;

    // skip extended header (v2.3/2.4)
    if ((flags & 0x40) != 0 && version >= 3 && tag.length >= 4) {
      final ext = version == 4 ? _synchsafe(tag, 0) : _be32(tag, 0) + 4;
      pos = ext;
    }

    final idLen = version == 2 ? 3 : 4;
    final hdrLen = version == 2 ? 6 : 10;
    while (pos + hdrLen <= tag.length) {
      if (tag[pos] == 0) break; // padding
      final id = String.fromCharCodes(tag.sublist(pos, pos + idLen));
      int fsize;
      if (version == 2) {
        fsize = (tag[pos + 3] << 16) | (tag[pos + 4] << 8) | tag[pos + 5];
      } else if (version == 3) {
        fsize = _be32(tag, pos + 4);
      } else {
        fsize = _synchsafe(tag, pos + 4);
      }
      final start = pos + hdrLen;
      final end = start + fsize;
      if (fsize <= 0 || end > tag.length) break;

      if (id == 'APIC' || id == 'PIC') {
        final pic = _id3Picture(tag.sublist(start, end), version == 2);
        if (pic != null) return pic;
      }
      pos = end;
    }
    return null;
  }

  static Uint8List? _id3Picture(Uint8List d, bool v22) {
    if (d.length < 8) return null;
    final enc = d[0];
    var p = 1;
    if (v22) {
      p += 3; // 3-char image format
    } else {
      while (p < d.length && d[p] != 0) {
        p++;
      }
      p++; // mime terminator
    }
    p++; // picture type
    if (p >= d.length) return null;

    // description, terminated per encoding
    final wide = enc == 1 || enc == 2;
    if (wide) {
      while (p + 1 < d.length && !(d[p] == 0 && d[p + 1] == 0)) {
        p += 2;
      }
      p += 2;
    } else {
      while (p < d.length && d[p] != 0) {
        p++;
      }
      p++;
    }
    if (p >= d.length) return null;
    return _looksLikeImage(d, p) ? Uint8List.sublistView(d, p) : _scanForImage(d, p);
  }

  // ----------------------------------------------------------------- FLAC

  static Future<Uint8List?> _flac(RandomAccessFile f) async {
    var pos = 4;
    final total = await f.length();
    while (pos + 4 <= total) {
      await f.setPosition(pos);
      final h = await f.read(4);
      if (h.length < 4) return null;
      final last = (h[0] & 0x80) != 0;
      final type = h[0] & 0x7F;
      final len = (h[1] << 16) | (h[2] << 8) | h[3];
      if (type == 6 && len > 32 && len <= _maxTag) {
        final b = await f.read(len);
        if (b.length < len) return null;
        var p = 4; // picture type
        final mimeLen = _be32(b, p);
        p += 4 + mimeLen;
        if (p + 4 > b.length) return null;
        final descLen = _be32(b, p);
        p += 4 + descLen + 16; // w,h,depth,colors
        if (p + 4 > b.length) return null;
        final dataLen = _be32(b, p);
        p += 4;
        if (dataLen <= 0 || p + dataLen > b.length) return null;
        return Uint8List.sublistView(b, p, p + dataLen);
      }
      if (last) break;
      pos += 4 + len;
    }
    return null;
  }

  // ------------------------------------------------------------------ MP4

  static Future<Uint8List?> _mp4(RandomAccessFile f) async {
    final total = await f.length();
    var pos = 0;
    while (pos + 8 <= total) {
      await f.setPosition(pos);
      final h = await f.read(16);
      if (h.length < 8) return null;
      var size = _be32(h, 0);
      final type = String.fromCharCodes(h.sublist(4, 8));
      var hdr = 8;
      if (size == 1 && h.length >= 16) {
        size = (_be32(h, 8) << 32) | _be32(h, 12);
        hdr = 16;
      } else if (size == 0) {
        size = total - pos;
      }
      if (size < hdr) return null;
      if (type == 'moov') {
        final bodyLen = size - hdr;
        if (bodyLen > _maxTag) return null;
        await f.setPosition(pos + hdr);
        final body = await f.read(bodyLen);
        return _mp4Find(body, 0, body.length);
      }
      pos += size;
    }
    return null;
  }

  static Uint8List? _mp4Find(Uint8List b, int start, int end) {
    var p = start;
    while (p + 8 <= end) {
      final size = _be32(b, p);
      final type = String.fromCharCodes(b.sublist(p + 4, p + 8));
      if (size < 8 || p + size > end) return null;
      final bodyStart = p + 8;
      final bodyEnd = p + size;
      if (type == 'covr') {
        // child 'data' atom: size, 'data', type(4), locale(4), payload
        if (bodyStart + 16 <= bodyEnd) {
          return Uint8List.sublistView(b, bodyStart + 16, bodyEnd);
        }
        return null;
      }
      if (type == 'udta' || type == 'ilst' || type == 'meta') {
        final r = _mp4Find(b, type == 'meta' ? bodyStart + 4 : bodyStart, bodyEnd);
        if (r != null) return r;
      }
      p += size;
    }
    return null;
  }

  // -------------------------------------------------------------- helpers

  static bool _looksLikeImage(Uint8List d, int p) {
    if (p + 4 > d.length) return false;
    // JPEG, PNG, GIF, BMP, WEBP(RIFF)
    return (d[p] == 0xFF && d[p + 1] == 0xD8) ||
        (d[p] == 0x89 && d[p + 1] == 0x50) ||
        (d[p] == 0x47 && d[p + 1] == 0x49) ||
        (d[p] == 0x42 && d[p + 1] == 0x4D) ||
        (d[p] == 0x52 && d[p + 1] == 0x49);
  }

  /// Fallback for odd description terminators: look a few bytes ahead.
  static Uint8List? _scanForImage(Uint8List d, int from) {
    final limit = (from + 8).clamp(0, d.length);
    for (var i = from; i < limit; i++) {
      if (_looksLikeImage(d, i)) return Uint8List.sublistView(d, i);
    }
    return null;
  }
}
