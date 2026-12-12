// T-034: Settings "Delete all my data" (repo.deleteAll) must also remove climbs + wishlist (as clearLocal does).
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/data/data.dart';

import '../data/peaks_helpers.dart';
import 'sync_fakes.dart';

const uA = '00000000-0000-4000-8000-00000000000a';

void main() {
  Future<(Device, DriftPeaksRepository)> open() async {
    final dev = await Device.open(FakeRemote());
    addTearDown(dev.db.close);
    await PeaksRef.load(dev.db, assetJson: peaksFixtureV1());
    return (dev, DriftPeaksRepository(dev.db));
  }

  test('guest: deleteAll removes climbs + wishlist', () async {
    final (dev, peaks) = await open();
    await peaks.addClimb(pA, year: 2020);
    await peaks.addToWishlist(pB);
    await dev.repo.deleteAll();
    expect(await peaks.climbsFor(pA), isEmpty);
    expect(await peaks.wishlist(), isEmpty);
  });

  test('signed in: deleteAll tombstones climbs + wishlist (dirty, so the delete syncs)', () async {
    final (dev, peaks) = await open();
    await peaks.addClimb(pA, year: 2020);
    await peaks.addToWishlist(pB);
    await dev.sync.syncNow(uA);
    await dev.repo.deleteAll();
    expect(await peaks.climbsFor(pA), isEmpty);
    expect(await peaks.wishlist(), isEmpty);
    final climbs = await dev.db.select(dev.db.climbs).get();
    expect(climbs.every((c) => c.deletedAt != null && c.dirty), isTrue);
  });
}
