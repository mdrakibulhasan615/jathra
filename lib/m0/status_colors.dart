import 'package:material_ui/material_ui.dart';

import '../design/design.dart';

/// Country status on the M0 map. Maps one to one to the T-002 [StatusKind].
enum Status {
  been(StatusKind.been),
  lived(StatusKind.lived),
  wishlist(StatusKind.wishlist),
  unmarked(StatusKind.unmarked);

  const Status(this.kind);
  final StatusKind kind;
}

/// Fill colour for a status. Reads the T-002 tokens. No new colours.
Color statusColor(Status s, Brightness b) => StatusStyle.of(s.kind).color(b);
