// T-012 codec: strip metadata, bake orientation, resize, compress (PHO-02..PHO-04).
// Needs package `image` in pubspec (Builder adds it).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:summit_tracker/photos/photo_codec.dart';
import 'package:summit_tracker/photos/photo_store.dart';

const maxBytes = 409600;

/// Little-endian TIFF: IFD0 {Orientation, GPS IFD pointer}; GPS IFD {LatitudeRef 'N', Latitude 3/10/0}.
Uint8List exifApp1({int orientation = 1}) {
  final t = ByteData(92);
  var o = 0;
  void u8(int v) => t.setUint8(o++, v);
  void u16(int v) { t.setUint16(o, v, Endian.little); o += 2; }
  void u32(int v) { t.setUint32(o, v, Endian.little); o += 4; }
  u8(0x49); u8(0x49); u16(42); u32(8);
  u16(2); // IFD0 at 8
  u16(0x0112); u16(3); u32(1); u16(orientation); u16(0);
  u16(0x8825); u16(4); u32(1); u32(38);
  u32(0);
  u16(2); // GPS IFD at 38
  u16(0x0001); u16(2); u32(2); u8(0x4E); u8(0); u8(0); u8(0);
  u16(0x0002); u16(5); u32(3); u32(68);
  u32(0);
  for (final v in [3, 10, 0]) { u32(v); u32(1); } // rationals at 68
  final body = [...'Exif'.codeUnits, 0, 0, ...t.buffer.asUint8List()];
  final len = body.length + 2;
  return Uint8List.fromList([0xFF, 0xE1, len >> 8, len & 0xFF, ...body]);
}

/// JPEG with an EXIF APP1 (GPS + orientation) right after SOI.
Uint8List jpegWithExif(img.Image src, {int orientation = 1}) {
  final j = img.encodeJpg(src, quality: 90);
  return Uint8List.fromList([...j.take(2), ...exifApp1(orientation: orientation), ...j.skip(2)]);
}

/// Marker codes of the segments before SOS.
List<int> markers(Uint8List b) {
  final out = <int>[];
  var i = 2;
  while (i + 4 <= b.length && b[i] == 0xFF) {
    final m = b[i + 1];
    out.add(m);
    if (m == 0xDA) break;
    i += 2 + ((b[i + 2] << 8) | b[i + 3]);
  }
  return out;
}

img.Image gradient(int w, int h) {
  final im = img.Image(width: w, height: h);
  for (final p in im) {
    p..r = p.x * 255 ~/ w..g = p.y * 255 ~/ h..b = 128;
  }
  return im;
}

void main() {
  test('fixture self-check: input has GPS exif', () {
    final src = jpegWithExif(gradient(64, 48));
    expect(markers(src), contains(0xE1));
    expect(img.decodeJpg(src)!.exif.gpsIfd.isEmpty, isFalse);
  });

  test('strips EXIF/GPS, long edge <= 1600, thumb <= 320, bytes <= maxBytes', () {
    final out = preparePhoto(jpegWithExif(gradient(2400, 1600)), maxBytes: maxBytes);
    for (final b in [out.full, out.thumb]) {
      expect(b.sublist(0, 2), [0xFF, 0xD8], reason: 'JPEG');
      expect(markers(b), isNot(contains(0xE1)), reason: 'no APP1 (EXIF/XMP)');
      final d = img.decodeJpg(b)!;
      expect(d.exif.isEmpty, isTrue);
      expect(d.exif.gpsIfd.isEmpty, isTrue);
    }
    final full = img.decodeJpg(out.full)!, thumb = img.decodeJpg(out.thumb)!;
    expect(full.width, 1600);
    expect((full.height - 1067).abs() <= 1, isTrue, reason: 'aspect kept: ${full.height}');
    expect([out.width, out.height], [full.width, full.height]);
    expect(thumb.width > thumb.height ? thumb.width : thumb.height, lessThanOrEqualTo(320));
    expect(out.full.length, lessThanOrEqualTo(maxBytes));
    expect(out.thumb.length, lessThan(out.full.length));
  });

  test('small photo is not upscaled', () {
    final out = preparePhoto(jpegWithExif(gradient(800, 600)), maxBytes: maxBytes);
    expect([out.width, out.height], [800, 600]);
  });

  test('orientation 6 is baked in (rotated 90 cw), then removed', () {
    final src = img.Image(width: 200, height: 100);
    img.fill(src, color: img.ColorRgb8(0, 0, 255));
    img.fillRect(src, x1: 0, y1: 0, x2: 99, y2: 99, color: img.ColorRgb8(255, 0, 0)); // left half red
    final out = preparePhoto(jpegWithExif(src, orientation: 6), maxBytes: maxBytes);
    expect([out.width, out.height], [100, 200]);
    final d = img.decodeJpg(out.full)!;
    expect([d.width, d.height], [100, 200]);
    expect(d.exif.imageIfd.orientation ?? 1, 1);
    final top = d.getPixel(50, 30), bottom = d.getPixel(50, 170);
    expect(top.r > 200 && top.b < 60, isTrue, reason: 'left (red) goes to the top: $top');
    expect(bottom.b > 200 && bottom.r < 60, isTrue, reason: 'right (blue) goes to the bottom: $bottom');
  });

  test('PNG input -> JPEG output', () {
    final out = preparePhoto(img.encodePng(gradient(300, 200)), maxBytes: maxBytes);
    expect(out.full.sublist(0, 2), [0xFF, 0xD8]);
  });

  test('garbage -> PhotoUnreadable', () {
    expect(() => preparePhoto(Uint8List.fromList(List.generate(500, (i) => i * 7 % 256)), maxBytes: maxBytes),
        throwsA(isA<PhotoUnreadable>()));
    expect(() => preparePhoto(Uint8List(0), maxBytes: maxBytes), throwsA(isA<PhotoUnreadable>()));
  });

  test('cannot fit maxBytes 100 -> PhotoTooLarge', () {
    expect(() => preparePhoto(jpegWithExif(gradient(1200, 900)), maxBytes: 100), throwsA(isA<PhotoTooLarge>()));
  });
}
