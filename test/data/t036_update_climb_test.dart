// T-036 tests (written first). Contract for the Builder:
//  PeaksRepository.updateClimb(String id, {required int year, int? month, int? day, String? route, String? partners,
//   String? notes}) -> Future<void>. Full replace of the editable fields (null clears). Same validation as addClimb
//   (ArgumentError). Sets dirty = true, updatedAt strictly after the old one (_after). Keeps id, peakId, createdAt.
//   Unknown or soft-deleted id -> ArgumentError, nothing written.
// "First climb clears the wishlist" is already covered in peaks_repository_test.dart ('first climb clears the wishlist
//  for that peak only'); here only: an edit never touches the wishlist.
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import 'data_helpers.dart';
import 'peaks_helpers.dart';

void main() {
  late AppDb db;
  late DriftPeaksRepository repo;

  setUp(() async {
    db = AppDb.memory();
    await PeaksRef.load(db, assetJson: peaksFixtureV1());
    repo = DriftPeaksRepository(db, now: fakeClock());
  });
  tearDown(() => db.close());

  Future<Climb> row(String id) => (db.select(db.climbs)..where((c) => c.id.equals(id))).getSingle();
  Future<void> clean() => db.update(db.climbs).write(const ClimbsCompanion(dirty: Value(false)));

  test('updates all fields, sets dirty, bumps updatedAt, keeps id/peak/createdAt', () async {
    final c = await repo.addClimb(pA, year: 2019, route: 'Old', partners: 'P', notes: 'N');
    await clean();
    await repo.updateClimb(c.id, year: 2020, month: 5, day: 7, route: 'South Col', partners: 'Ana', notes: 'Windy');
    final r = await row(c.id);
    expect([r.year, r.month, r.day, r.route, r.partners, r.notes], [2020, 5, 7, 'South Col', 'Ana', 'Windy']);
    expect([r.id, r.peakId, r.createdAt], [c.id, pA, c.createdAt]);
    expect(r.dirty, isTrue);
    expect(r.updatedAt.isAfter(c.updatedAt), isTrue);
    expect(r.deletedAt, isNull);
  });

  test('null clears optional fields', () async {
    final c = await repo.addClimb(pA, year: 2019, month: 3, day: 2, route: 'R', partners: 'P', notes: 'N');
    await repo.updateClimb(c.id, year: 2019);
    final r = await row(c.id);
    expect([r.month, r.day, r.route, r.partners, r.notes], [null, null, null, null, null]);
  });

  test('updatedAt is after the old row even when the clock is behind', () async {
    final late = DateTime.utc(2030);
    final c = await repo.addClimb(pA, year: 2019);
    await (db.update(db.climbs)..where((x) => x.id.equals(c.id))).write(ClimbsCompanion(updatedAt: Value(late)));
    await repo.updateClimb(c.id, year: 2020);
    expect((await row(c.id)).updatedAt.isAfter(late), isTrue);
  });

  test('validation like addClimb; nothing written on error', () async {
    final c = await repo.addClimb(pA, year: 2019, route: 'Keep');
    await clean();
    final bad = <Future<void> Function()>[
      () => repo.updateClimb(c.id, year: 1899),
      () => repo.updateClimb(c.id, year: 2028), // fake clock is 2026: max 2027
      () => repo.updateClimb(c.id, year: 2020, month: 0),
      () => repo.updateClimb(c.id, year: 2020, month: 13),
      () => repo.updateClimb(c.id, year: 2020, day: 5), // day without month
      () => repo.updateClimb(c.id, year: 2020, month: 1, day: 0),
      () => repo.updateClimb(c.id, year: 2020, month: 1, day: 32),
      () => repo.updateClimb(c.id, year: 2020, notes: 'x' * (DriftPeaksRepository.maxNotes + 1)),
      () => repo.updateClimb(c.id, year: 2020, route: 'x' * (DriftPeaksRepository.maxRoute + 1)),
      () => repo.updateClimb(c.id, year: 2020, partners: 'x' * (DriftPeaksRepository.maxPartners + 1)),
    ];
    for (final (i, f) in bad.indexed) {
      await expectLater(f(), throwsArgumentError, reason: 'case $i');
    }
    final r = await row(c.id);
    expect([r.year, r.route, r.dirty], [2019, 'Keep', false]);
  });

  test('limits are inclusive', () async {
    final c = await repo.addClimb(pA, year: 2019);
    await repo.updateClimb(c.id,
        year: 1900,
        month: 12,
        day: 31,
        notes: 'n' * DriftPeaksRepository.maxNotes,
        route: 'r' * DriftPeaksRepository.maxRoute,
        partners: 'p' * DriftPeaksRepository.maxPartners);
    expect((await row(c.id)).notes, hasLength(DriftPeaksRepository.maxNotes));
  });

  test('unknown id -> ArgumentError', () async {
    await expectLater(repo.updateClimb('nope', year: 2020), throwsArgumentError);
    expect(await db.select(db.climbs).get(), isEmpty);
  });

  test('soft-deleted id -> ArgumentError, row stays deleted and unchanged', () async {
    final c = await repo.addClimb(pA, year: 2019);
    await repo.deleteClimb(c.id);
    final before = await row(c.id);
    await expectLater(repo.updateClimb(c.id, year: 2020), throwsArgumentError);
    final after = await row(c.id);
    expect([after.year, after.deletedAt, after.updatedAt], [2019, before.deletedAt, before.updatedAt]);
  });

  test('edit never touches the wishlist; climbsFor reflects the new date order', () async {
    final a = await repo.addClimb(pA, year: 2018);
    await repo.addClimb(pA, year: 2020);
    await repo.addToWishlist(pA); // re-added after the first climb (allowed, T-033)
    await repo.updateClimb(a.id, year: 2024);
    expect(await repo.isWishlisted(pA), isTrue);
    expect([for (final c in await repo.climbsFor(pA)) c.year], [2024, 2020]);
  });
}
