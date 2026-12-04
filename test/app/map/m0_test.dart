import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

void main() {
  for (final s in Status.values) {
    for (final b in Brightness.values) {
      test('statusColor $s $b reads the T-002 token', () {
        expect(statusColor(s, b), StatusStyle.of(s.kind).color(b));
      });
    }
  }
}
