import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

void main() {
  for (final s in Status.values) {
    test('statusColor $s reads the status token', () {
      expect(statusColor(s), StatusStyle.of(s.kind).color0);
    });
  }
}
