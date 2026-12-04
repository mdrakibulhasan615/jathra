import 'package:material_ui/material_ui.dart';

import '../../data/place_status.dart';
import '../../design/design.dart';

/// Country status on the M0 map. Maps one to one to the T-002 [StatusKind].
enum Status {
  been(StatusKind.been),
  lived(StatusKind.lived),
  wishlist(StatusKind.wishlist),
  unmarked(StatusKind.unmarked);

  const Status(this.kind);
  final StatusKind kind;

  /// The pure status used by the data layer (T-009).
  PlaceStatus toPlaceStatus() => PlaceStatus.values.byName(name);

  /// Reverse of [toPlaceStatus].
  static Status fromPlace(PlaceStatus p) => Status.values.byName(p.name);
}

/// Fill colour for a status. Reads the glass status tokens. No new colours.
Color statusColor(Status s) => StatusStyle.of(s.kind).color0;

/// Keeps only the marks whose status is in [shown] (T-027 filter).
/// Lived implies Been (T-029): with Lived hidden and Been shown, a lived mark shows as Been.
Map<String, PlaceStatus> filterMarks(Map<String, PlaceStatus> marks, Set<Status> shown) => {
  for (final e in marks.entries)
    if (shown.contains(Status.fromPlace(e.value)))
      e.key: e.value
    else if (e.value == PlaceStatus.lived && shown.contains(Status.been))
      e.key: PlaceStatus.been,
};
