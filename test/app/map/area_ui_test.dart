import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/hatch_tile.dart';

void main() {
  testWidgets('hatch tile builds, 32 px', (t) async {
    await t.runAsync(() async {
      final img = await buildHatchTile();
      expect([img.width, img.height], [32, 32]);
    });
  });
}
