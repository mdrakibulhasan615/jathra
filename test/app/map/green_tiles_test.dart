// T-024 tests first: green tiles first-run copy, shipped asset length, green style.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/green_tiles.dart';
import 'package:summit_tracker/app/map/maplibre_probe.dart';

const _asset = 'assets/green/green_moss_z6.v1.pmtiles';
const _style = 'assets/m0/maplibre_style_green.json';

void main() {
  group('ensureGreenTiles', () {
    late Directory dir;
    var loads = 0;

    Future<ByteData> good() async {
      loads++;
      return ByteData.sublistView(Uint8List.fromList(List.generate(10, (i) => i)));
    }

    List<String> names() =>
        dir.listSync().map((e) => e.uri.pathSegments.last).toList()..sort();

    setUp(() {
      dir = Directory.systemTemp.createTempSync('t024_tiles_');
      loads = 0;
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<File> run({Future<ByteData> Function()? load}) => ensureGreenTiles(
      dir: dir,
      load: load ?? good,
      name: 'green_moss_z6.v1.pmtiles',
      size: 10,
    );

    test('fresh: copies the asset to the final file, no tmp left', () async {
      final f = await run();
      expect(f.path, endsWith('green_moss_z6.v1.pmtiles'));
      expect(f.isAbsolute, isTrue, reason: 'pmtiles://file:// needs an absolute path');
      expect(f.lengthSync(), 10);
      expect(f.readAsBytesSync(), List.generate(10, (i) => i));
      expect(names(), ['green_moss_z6.v1.pmtiles']);
      expect(loads, 1);
    });

    test('second run: the right file exists, so no load and no rewrite', () async {
      final f = File('${dir.path}/green_moss_z6.v1.pmtiles')..writeAsBytesSync(List.filled(10, 7));
      final got = await run();
      expect(loads, 0);
      expect(got.path, f.path);
      expect(got.readAsBytesSync(), List.filled(10, 7));
    });

    test('wrong size (cut copy): the file is written again', () async {
      File('${dir.path}/green_moss_z6.v1.pmtiles').writeAsBytesSync([1, 2, 3]);
      final f = await run();
      expect(loads, 1);
      expect(f.lengthSync(), 10);
      expect(names(), ['green_moss_z6.v1.pmtiles']);
    });

    test('app update: old green versions and tmp files go, other files stay', () async {
      File('${dir.path}/green_moss_z6.v0.pmtiles').writeAsBytesSync([1]);
      File('${dir.path}/green_moss_z6.v1.pmtiles.tmp').writeAsBytesSync([1]);
      File('${dir.path}/app.sqlite').writeAsBytesSync([1]);
      await run();
      expect(names(), ['app.sqlite', 'green_moss_z6.v1.pmtiles']);
    });

    test('load error: no file, no tmp, error goes up; the next call retries', () async {
      await expectLater(
        run(load: () async => throw const FileSystemException('disk full')),
        throwsA(isA<FileSystemException>()),
      );
      expect(names(), isEmpty);
      final f = await run();
      expect(f.lengthSync(), 10);
      expect(loads, 1);
    });

    test('concurrent calls: one copy, same file', () async {
      final r = await Future.wait([run(), run(), run()]);
      expect(loads, 1);
      expect(r.map((f) => f.path).toSet(), hasLength(1));
      expect(names(), ['green_moss_z6.v1.pmtiles']);
    });
  });

  test(
    'shipped asset length = greenTilesBytes; file name = greenTilesFile',
    () {
      expect(_asset, endsWith(greenTilesFile));
      expect(File(_asset).lengthSync(), greenTilesBytes);
    },
    skip: File(_asset).existsSync() ? false : 'Asset $_asset is missing: the Builder adds it in T-024.',
  );

  group('greenStyle', () {
    const geo = '{"type":"FeatureCollection","features":[]}';
    const path = '/data/user/0/app/files/green_moss_z6.v1.pmtiles';

    test('real asset: tiles url set, land injected, borders last', () {
      final out = jsonDecode(injectLand(greenStyle(File(_style).readAsStringSync(), path), geo)) as Map;
      final sources = out['sources'] as Map;
      expect((sources['color'] as Map)['url'], 'pmtiles://file://$path');
      expect((sources['color'] as Map)['tileSize'], 256);
      expect((sources['land'] as Map)['data'], {'type': 'FeatureCollection', 'features': <Object>[]});
      final layers = (out['layers'] as List).cast<Map>();
      expect(layers.last['id'], bordersLayerId);
      expect(layers.any((l) => l['type'] == 'raster' && l['source'] == 'color'), isTrue);
      expect(jsonEncode(out), isNot(contains('REPLACE_BY')));
    });

    test('a missing tiles placeholder throws; the land placeholder stays for injectLand', () {
      const noTiles = '{"sources":{"land":{"type":"geojson","data":"REPLACE_BY_CODE"}},"layers":[]}';
      const ok = '{"sources":{"color":{"type":"raster","url":"REPLACE_BY_TILES"},'
          '"land":{"type":"geojson","data":"REPLACE_BY_CODE"}},"layers":[]}';
      expect(() => greenStyle(noTiles, path), throwsStateError);
      expect(greenStyle(ok, path), contains(landPlaceholder));
    });
  });
}

