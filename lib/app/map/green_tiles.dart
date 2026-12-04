import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:path_provider/path_provider.dart';

/// Green map tiles (T-024): built by scripts/green_map/build_tiles.py. Source and sha256: assets/green/SOURCES.md.
/// A new build gets a new version in the name, so an app update copies it again.
const greenTilesFile = 'green_moss_z6.v1.pmtiles';
const greenTilesAsset = 'assets/green/$greenTilesFile';

/// Exact asset length. A file of another length is a cut copy and is written again.
const greenTilesBytes = 18874506;

/// Placeholder for the raster tiles url in assets/m0/maplibre_style_green.json.
const tilesPlaceholder = '"REPLACE_BY_TILES"';

final _pending = <String, Future<File>>{};

/// Copies the tiles asset to [dir]/[name] once. MapLibre reads pmtiles from a file path only.
/// - The final file with [size] bytes exists: returns it, no load.
/// - Else writes `<name>.tmp`, flushes, renames, then deletes other `green_*.pmtiles` and tmp files.
/// - On error: deletes the tmp file and rethrows; the next call tries again.
/// Calls for the same path at the same time share one copy.
Future<File> ensureGreenTiles({
  required Directory dir,
  required Future<ByteData> Function() load,
  String name = greenTilesFile,
  int size = greenTilesBytes,
}) {
  final target = File('${dir.absolute.path}/$name');
  final running = _pending[target.path];
  if (running != null) return running;
  final f = _pending[target.path] = _copy(dir.absolute, target, load, size);
  f.whenComplete(() => _pending.remove(target.path)).ignore();
  return f;
}

Future<File> _copy(Directory dir, File target, Future<ByteData> Function() load, int size) async {
  if (await target.exists() && await target.length() == size) return target;
  final tmp = File('${target.path}.tmp');
  try {
    final data = await load();
    await dir.create(recursive: true);
    await tmp.writeAsBytes(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes), flush: true);
    if (await tmp.length() != size) {
      throw FileSystemException('Green tiles: wrong size', tmp.path);
    }
    if (await target.exists()) await target.delete();
    await tmp.rename(target.path);
  } catch (_) {
    try {
      if (await tmp.exists()) await tmp.delete();
    } on FileSystemException {
      // the rethrow below reports the first error
    }
    rethrow;
  }
  await for (final e in dir.list()) {
    final n = e.uri.pathSegments.last;
    final old = n.startsWith('green_') && (n.endsWith('.pmtiles') || n.endsWith('.pmtiles.tmp'));
    if (e is File && old && n != target.uri.pathSegments.last) {
      try {
        await e.delete();
      } on FileSystemException {
        // shortcut: an old file that will not delete stays until the next copy; it costs space only
      }
    }
  }
  return target;
}

/// App storage copy of the shipped tiles (first green open, and start with the green look).
Future<File> prepareGreenTiles() async {
  final base = await getApplicationSupportDirectory();
  return ensureGreenTiles(
    dir: Directory('${base.path}/green'),
    load: () => rootBundle.load(greenTilesAsset),
  );
}

/// Puts the absolute [tilesPath] into the raster source. Call [injectLand] after it.
String greenStyle(String style, String tilesPath) {
  if (!style.contains(tilesPlaceholder)) {
    throw StateError('Style has no tiles placeholder.');
  }
  return style.replaceFirst(tilesPlaceholder, jsonEncode('pmtiles://file://$tilesPath'));
}
