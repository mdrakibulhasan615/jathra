import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/timeline/timeline.dart';

import '../../tool/gen_timeline_fixture.dart';

const _fx = 'test/fixtures/timeline';
Object _json(String name) =>
    jsonDecode(File('$_fx/$name').readAsStringSync()) as Object;
DateTime _t(String s) => DateTime.parse(s);

void main() {
  test('detector', () {
    expect(TimelineFormatDetector.detect(_json('android_small.json')), TimelineFormat.android);
    expect(TimelineFormatDetector.detect(_json('ios_small.json')), TimelineFormat.ios);
    expect(TimelineFormatDetector.detect(_json('legacy_records.json')), TimelineFormat.legacyRecords);
    expect(TimelineFormatDetector.detect(_json('legacy_semantic.json')), TimelineFormat.legacySemantic);
    expect(TimelineFormatDetector.detect(_json('empty_object.json')), TimelineFormat.unknown);
    expect(TimelineFormatDetector.detect('text'), TimelineFormat.unknown);
    expect(TimelineFormatDetector.detect(42), TimelineFormat.unknown);
  });

  void expectTrip(TimelineData d) {
    expect(d.visits, hasLength(1));
    expect(d.activities, hasLength(1));
    expect(d.paths, hasLength(1));
    final v = d.visits.single;
    expect(v.start.isAtSameMomentAs(_t('2024-03-01T07:00:00Z')), isTrue);
    expect(v.end.isAtSameMomentAs(_t('2024-03-01T08:00:00Z')), isTrue);
    expect(v.lat, 10.5);
    expect(v.lng, 20.25);
    final a = d.activities.single;
    expect(a.start.isAtSameMomentAs(_t('2024-03-01T08:00:00Z')), isTrue);
    expect(a.end.isAtSameMomentAs(_t('2024-03-01T08:30:00Z')), isTrue);
    expect([a.startLat, a.startLng, a.endLat, a.endLng], [10.5, 20.25, 10.6, 20.35]);
    final p = d.paths.single;
    expect(p.points, hasLength(2));
    expect([p.points[0].lat, p.points[0].lng], [10.6, 20.35]);
    expect([p.points[1].lat, p.points[1].lng], [-10.7, -20.45]);
    expect(p.points[0].time.isAtSameMomentAs(_t('2024-03-01T09:00:00Z')), isTrue);
    expect(p.points[1].time.isAtSameMomentAs(_t('2024-03-01T09:05:00Z')), isTrue);
  }

  group('android parser', () {
    test('small file: counts, exact values', () {
      expectTrip(const AndroidTimelineParser().parse(_json('android_small.json')));
    });
    test('odd values: unknown keys ignored, bad items skipped', () {
      final d = const AndroidTimelineParser().parse(_json('android_odd_values.json'));
      expect(d.visits, hasLength(1));
      expect(d.activities, hasLength(1));
      expect(d.paths, isEmpty);
    });
  });

  test('huge or infinite numbers are skipped, not a crash', () {
    const pt = '"10.5°, 20.25°"';
    final android = jsonDecode('{"semanticSegments":['
        '{"startTime":1e30,"endTime":0,"visit":{"topCandidate":{"placeLocation":{"latLng":$pt}}}},'
        '{"startTime":1e999,"endTime":0,"visit":{"topCandidate":{"placeLocation":{"latLng":$pt}}}},'
        '{"startTime":0,"endTime":0,"timelinePath":[{"point":$pt,"time":-1e999}]}'
        ']}') as Object;
    final a = const AndroidTimelineParser().parse(android);
    expect([a.visits, a.activities, a.paths], everyElement(isEmpty));
    final ios = jsonDecode('[{"startTime":"2024-03-01T10:00:00Z","endTime":"2024-03-01T10:10:00Z",'
        '"timelinePath":[{"point":"geo:10.6,20.35","durationMinutesOffsetFromStartTime":1e300},'
        '{"point":"geo:10.6,20.35","durationMinutesOffsetFromStartTime":"1e999"}]}]') as Object;
    expect(const IosTimelineParser().parse(ios).paths, isEmpty);
  });

  group('ios parser', () {
    test('small file: counts, exact values, offsets', () {
      expectTrip(const IosTimelineParser().parse(_json('ios_small.json')));
    });
    test('same trip gives same data as android', () {
      final a = const AndroidTimelineParser().parse(_json('android_small.json'));
      final i = const IosTimelineParser().parse(_json('ios_small.json'));
      expect(i.visits.single.lat, a.visits.single.lat);
      expect(i.visits.single.start.isAtSameMomentAs(a.visits.single.start), isTrue);
      expect(i.activities.single.endLng, a.activities.single.endLng);
      expect(i.paths.single.points.last.lat, a.paths.single.points.last.lat);
      expect(
        i.paths.single.points.last.time.isAtSameMomentAs(a.paths.single.points.last.time),
        isTrue,
      );
    });
  });

  group('importTimelineFile', () {
    test('android and ios files import', () async {
      expectTrip(await importTimelineFile('$_fx/android_small.json'));
      expectTrip(await importTimelineFile('$_fx/ios_small.json'));
    });
    for (final f in ['legacy_records.json', 'legacy_semantic.json', 'empty_object.json']) {
      test('$f is unsupported', () {
        expect(importTimelineFile('$_fx/$f'), throwsA(isA<UnsupportedTimelineFormat>()));
      });
    }
    for (final f in ['not_json.txt', 'android_truncated.json']) {
      test('$f is malformed', () {
        expect(importTimelineFile('$_fx/$f'), throwsA(isA<MalformedTimelineFile>()));
      });
    }
    test('missing file gives import exception', () {
      expect(importTimelineFile('$_fx/nope.json'), throwsA(isA<TimelineImportException>()));
    });
    test('array without segments is unsupported; empty array is empty data', () async {
      expect(TimelineFormatDetector.detect([1, 2]), TimelineFormat.unknown);
      expect(() => const IosTimelineParser().parse([1, 2]), throwsA(isA<UnsupportedTimelineFormat>()));
      final dir = Directory.systemTemp.createTempSync('tl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final bad = File('${dir.path}/a.json')..writeAsStringSync('[1,2,{"x":1}]');
      await expectLater(importTimelineFile(bad.path), throwsA(isA<UnsupportedTimelineFormat>()));
      final empty = File('${dir.path}/e.json')..writeAsStringSync('[]');
      final d = await importTimelineFile(empty.path);
      expect([d.visits, d.activities, d.paths], everyElement(isEmpty));
    });
    test('BOM is accepted; invalid UTF-8 is malformed', () async {
      final dir = Directory.systemTemp.createTempSync('tl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final src = File('$_fx/android_small.json').readAsBytesSync();
      final bom = File('${dir.path}/bom.json')..writeAsBytesSync([0xEF, 0xBB, 0xBF, ...src]);
      expectTrip(await importTimelineFile(bom.path));
      final bad = File('${dir.path}/bad.json')..writeAsBytesSync([0x7B, 0xFF, 0x7D]);
      await expectLater(importTimelineFile(bad.path), throwsA(isA<MalformedTimelineFile>()));
    });
    test('empty file is malformed', () {
      final dir = Directory.systemTemp.createTempSync('tl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/e.json')..writeAsStringSync('');
      expect(importTimelineFile(f.path), throwsA(isA<MalformedTimelineFile>()));
    });
    test('error text has no coordinates or raw JSON', () async {
      for (final f in ['android_truncated.json', 'legacy_records.json', 'not_json.txt']) {
        try {
          await importTimelineFile('$_fx/$f');
          fail('must throw');
        } on TimelineImportException catch (e) {
          final text = e.toString();
          for (final leak in ['10.5', '20.25', '105000000', 'semanticSegments', 'latLng', 'locations']) {
            expect(text.contains(leak), isFalse, reason: '$f leaks $leak');
          }
        }
      }
    });
    test('large file imports and main isolate does not freeze', () async {
      const n = 60000;
      final dir = Directory.systemTemp.createTempSync('tl');
      addTearDown(() => dir.deleteSync(recursive: true));
      final f = File('${dir.path}/big.json')..writeAsStringSync(buildLargeAndroid(n));
      var last = Stopwatch()..start();
      var maxGap = 0;
      final timer = Timer.periodic(const Duration(milliseconds: 10), (_) {
        if (last.elapsedMilliseconds > maxGap) maxGap = last.elapsedMilliseconds;
        last = Stopwatch()..start();
      });
      final d = await importTimelineFile(f.path);
      timer.cancel();
      expect(d.visits.length + d.activities.length + d.paths.length, n);
      expect(maxGap, lessThan(100));
    });
    test('real export parses (skips if folder empty)', () async {
      final dir = Directory('$_fx/real');
      final files = dir.existsSync()
          ? dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json'))
          : <File>[];
      if (files.isEmpty) return;
      for (final f in files) {
        await importTimelineFile(f.path);
      }
    });
  });

  test('no print or debugPrint in lib/timeline', () {
    final dir = Directory('lib/timeline');
    expect(dir.existsSync(), isTrue);
    final re = RegExp(r'\b(print|debugPrint)\s*\(');
    for (final f in dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      expect(re.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
  });
}
