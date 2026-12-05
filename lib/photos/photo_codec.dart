// T-012 codec (PHO-02..PHO-04): bake orientation, drop all metadata, resize, JPEG compress.
// Pure Dart: the app runs it through compute().
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'photo_store.dart';

class PhotoBlobs {
  const PhotoBlobs({required this.full, required this.thumb, required this.width, required this.height});
  final Uint8List full, thumb;
  final int width, height;
}

const _fullEdge = 1600, _thumbEdge = 320;

/// Re-encodes [src] (any format the `image` package reads) as metadata-free JPEGs.
/// Throws [PhotoUnreadable] or [PhotoTooLarge] (full still above [maxBytes] at quality 50).
PhotoBlobs preparePhoto(Uint8List src, {required int maxBytes}) {
  img.Image? decoded;
  try {
    decoded = src.isEmpty ? null : img.decodeImage(src);
  } catch (_) {
    decoded = null;
  }
  if (decoded == null || decoded.width == 0 || decoded.height == 0) throw const PhotoUnreadable();

  final baked = img.bakeOrientation(decoded);
  final full = _fit(baked, _fullEdge);
  final thumb = _fit(baked, _thumbEdge);

  Uint8List? fullJpg;
  for (var q = 80; q >= 50; q -= 10) {
    final b = img.encodeJpg(full, quality: q);
    if (b.length <= maxBytes) {
      fullJpg = b;
      break;
    }
  }
  if (fullJpg == null) throw const PhotoTooLarge();
  return PhotoBlobs(full: fullJpg, thumb: img.encodeJpg(thumb, quality: 70), width: full.width, height: full.height);
}

/// Long edge <= [edge] (no upscale), with EXIF, ICC and text chunks removed.
img.Image _fit(img.Image src, int edge) {
  final long = src.width > src.height ? src.width : src.height;
  final out = long <= edge
      ? img.Image.from(src)
      : src.width >= src.height
          ? img.copyResize(src, width: edge, interpolation: img.Interpolation.average)
          : img.copyResize(src, height: edge, interpolation: img.Interpolation.average);
  return out
    ..exif = img.ExifData()
    ..iccProfile = null
    ..textData = null;
}
