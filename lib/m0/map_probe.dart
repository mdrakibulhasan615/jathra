import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'status_colors.dart';

/// Thin adapter that the Mapbox and MapLibre tests implement (T-003).
abstract class MapProbe {
  /// true = globe, false = flat map.
  void setProjection(bool globe);

  /// Colour one country by its ISO_A3 code.
  void setStatus(String iso3, Status status);

  /// ISO_A3 code of a tapped country. Not emitted for an ocean tap.
  Stream<String> get onCountryTap;

  /// Message for the error banner (missing token, no network). null = no error.
  ValueListenable<String?> get error;

  Widget build(BuildContext context);

  /// Release streams and controllers.
  void dispose();
}
