import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'status_colors.dart';

/// Thin adapter that the map provider tests implement (T-003).
abstract class MapProbe {
  /// true = globe, false = flat map.
  void setProjection(bool globe);

  /// Replaces all country colours. Key = ISO_A3 code. Absent or unmarked = no colour.
  void setStatuses(Map<String, Status> statuses);

  /// Moves the camera to a point. No-op before the map exists.
  void focus(double lon, double lat, double zoom);

  /// Animates the zoom by [delta] levels (+1 in, -1 out). No-op before the map exists.
  void zoomBy(double delta);

  /// ISO_A3 code of a tapped country. Not emitted for an ocean tap.
  Stream<String> get onCountryTap;

  /// Replaces the peak pins (T-039). [geojson] = `peakGeoJson` of the shown peaks. Default: no pins (globe).
  void setPeaks(String geojson) {}

  /// Peak id of a tapped pin. Default: never.
  Stream<String> get onPeakTap => const Stream.empty();

  /// Message for the error banner (missing token, no network). null = no error.
  ValueListenable<String?> get error;

  Widget build(BuildContext context);

  /// Release streams and controllers.
  void dispose();
}
