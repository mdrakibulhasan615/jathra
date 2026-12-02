import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

class RouteInfo {
  const RouteInfo({required this.id, required this.title});
  final String id;
  final String title;
}

/// What the 3D route page needs from the map. The Builder implements it (Mapbox).
/// The page starts with terrain on, exaggeration 1.5 and pitch 60. The controller must match.
abstract class Route3dController {
  ValueListenable<List<RouteInfo>> get routes;
  ValueListenable<String?> get selectedRouteId;
  ValueListenable<String?> get error;
  ValueListenable<String?> get note;
  ValueListenable<bool> get replaying;

  /// true when the map style is set up. Replay needs it.
  ValueListenable<bool> get ready;

  void setTerrain(bool on);
  void setExaggeration(double value);
  void setPitch(double degrees);
  void selectRoute(String id);
  void replay();
  void stop();
  Widget buildMap(BuildContext context);
  void dispose();
}
