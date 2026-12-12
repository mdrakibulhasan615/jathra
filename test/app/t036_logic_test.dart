// T-036 pure helpers: partial climb date (D-005) and the "Mark <country> as Been?" offer rule.
import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/mountains/climb_format.dart';
import 'package:summit_tracker/data/place_status.dart';

void main() {
  group('formatPartialDate', () {
    test('year only', () => expect(formatPartialDate(2019, null, null), '2019'));
    test('year + month', () => expect(formatPartialDate(2019, 3, null), 'March 2019'));
    test('full date', () => expect(formatPartialDate(2026, 3, 14), '14 March 2026'));
    test('day without month shows the year only', () => expect(formatPartialDate(2026, null, 14), '2026'));
    test('first and last month names', () {
      expect(formatPartialDate(2020, 1, 1), '1 January 2020');
      expect(formatPartialDate(2020, 12, 31), '31 December 2020');
    });
  });

  group('daysInMonth', () {
    test('leap and non-leap February, 30/31-day months', () {
      expect(daysInMonth(2024, 2), 29);
      expect(daysInMonth(2023, 2), 28);
      expect(daysInMonth(1900, 2), 28);
      expect(daysInMonth(2000, 2), 29);
      expect(daysInMonth(2023, 4), 30);
      expect(daysInMonth(2023, 12), 31);
    });
  });

  group('countryOfferTargets', () {
    test('none when every country is Been or Lived', () {
      expect(countryOfferTargets(['NPL', 'CHN'], {'NPL': PlaceStatus.been, 'CHN': PlaceStatus.lived}), isEmpty);
    });
    test('one country not on the map', () {
      expect(countryOfferTargets(['MYS'], {}), ['MYS']);
    });
    test('wishlist and unmarked still get the offer', () {
      expect(countryOfferTargets(['MYS', 'NPL'], {'MYS': PlaceStatus.wishlist, 'NPL': PlaceStatus.unmarked}), ['MYS', 'NPL']);
    });
    test('border peak: both listed, input order kept', () {
      expect(countryOfferTargets(['NPL', 'CHN'], {}), ['NPL', 'CHN']);
    });
    test('border peak: only the country not Been is listed', () {
      expect(countryOfferTargets(['NPL', 'CHN'], {'CHN': PlaceStatus.been}), ['NPL']);
    });
    test('peak with no countries: no offer', () => expect(countryOfferTargets([], {}), isEmpty));
  });
}
