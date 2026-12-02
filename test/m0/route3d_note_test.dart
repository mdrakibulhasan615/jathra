import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/m0/route3d/mapbox_route3d.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 10);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));
  const tile = '${tileNotePrefix}ERR_CONNECTION_CLOSED';

  group('clearTileNote', () {
    test('clears after idle and 2 s with no new error', () {
      expect(clearTileNote(tile, t0, at(500), at(2000)), isTrue);
    });
    test('keeps the note before 2 s have passed', () {
      expect(clearTileNote(tile, t0, at(500), at(1999)), isFalse);
    });
    test('keeps the note when the last idle is before the error', () {
      expect(clearTileNote(tile, at(1000), t0, at(5000)), isFalse);
      expect(clearTileNote(tile, t0, null, at(5000)), isFalse);
    });
    test('never clears other notes', () {
      expect(clearTileNote('Terrain did not load', t0, at(500), at(9000)),
          isFalse);
      expect(clearTileNote(null, t0, at(500), at(9000)), isFalse);
    });
  });

  test('fitPadding: 48 on a big map, 15 % of the short side on a small map', () {
    expect(fitPadding(400, 600), 48);
    expect(fitPadding(400, 200), closeTo(30, 1e-9));
    expect(fitPadding(0, 0), 0);
  });
}
