import '../../data/place_status.dart';

/// Month names for climb dates (English UI).
const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Climb date with only the given parts (D-005): "14 March 2026", "March 2019", "2019".
/// A day without a month is ignored (the repo never stores one).
String formatPartialDate(int year, int? month, int? day) => switch ((month, day)) {
      (final m?, final d?) => '$d ${monthNames[m - 1]} $year',
      (final m?, null) => '${monthNames[m - 1]} $year',
      _ => '$year',
    };

/// Days in [month] of [year] (leap years count).
int daysInMonth(int year, int month) => DateTime.utc(year, month + 1, 0).day;

/// Countries to offer "Mark `<country>` as Been?" after a climb (D-005): the peak's countries not Been or Lived.
/// Empty = no offer. More than one (border peak) = the user picks which. Never auto-marks.
List<String> countryOfferTargets(List<String> peakCountries, Map<String, PlaceStatus> statusById) => [
      for (final c in peakCountries)
        if (statusById[c] != PlaceStatus.been && statusById[c] != PlaceStatus.lived) c,
    ];
