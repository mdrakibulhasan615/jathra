import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

void main() {
  final kinds = StatusKind.values;

  test('status styles differ by colour, pattern and icon (NFR-05)', () {
    for (final b in Brightness.values) {
      expect(kinds.map((k) => StatusStyle.of(k).color(b)).toSet().length, kinds.length);
    }
    expect(kinds.map((k) => StatusStyle.of(k).pattern).toSet().length, kinds.length);
    final icons = kinds.map((k) => StatusStyle.of(k).icon).whereType<IconData>();
    expect(icons.toSet().length, icons.length);
    expect(StatusStyle.of(StatusKind.unmarked).icon, isNull);
  });

  test('status colours are >= 3:1 on background and surface in both modes', () {
    for (final b in Brightness.values) {
      final c = AppColors.forBrightness(b);
      for (final k in kinds) {
        final s = StatusStyle.of(k).color(b);
        expect(contrastRatio(s, c.background), greaterThanOrEqualTo(3), reason: '$k $b');
        expect(contrastRatio(s, c.surface), greaterThanOrEqualTo(3), reason: '$k $b');
      }
    }
  });

  test('text tokens meet 4.5:1 and field border 3:1', () {
    for (final b in Brightness.values) {
      final c = AppColors.forBrightness(b);
      expect(contrastRatio(c.text, c.background), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.textMuted, c.background), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.error, c.surface), greaterThanOrEqualTo(4.5));
      expect(contrastRatio(c.outlineStrong, c.surface), greaterThanOrEqualTo(3));
      expect(contrastRatio(c.focusRing, c.background), greaterThanOrEqualTo(3));
    }
  });

  test('chip label (text colour) on status tint is >= 4.5:1', () {
    for (final b in Brightness.values) {
      final c = AppColors.forBrightness(b);
      for (final k in kinds) {
        final tint = Color.alphaBlend(
            StatusStyle.of(k).color(b).withValues(alpha: .12), c.surface);
        expect(contrastRatio(c.text, tint), greaterThanOrEqualTo(4.5), reason: '$k $b');
      }
    }
  });

  test('theme uses Inter and matches mode', () {
    for (final b in Brightness.values) {
      final t = buildTheme(b);
      expect(t.brightness, b);
      expect(t.textTheme.bodyLarge!.fontFamily, 'Inter');
      expect(t.scaffoldBackgroundColor, AppColors.forBrightness(b).background);
    }
  });

  test('spacing and tap target tokens', () {
    expect(Space.minTapTarget, 48);
    expect(Space.screenPadding(360), 16);
    expect(Space.screenPadding(600), 24);
  });
}
