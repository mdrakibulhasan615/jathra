import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:summit_tracker/design/design.dart';

/// Contrast of a (maybe translucent) colour drawn over an opaque base.
double over(Color fg, Color base) => contrastRatio(Color.alphaBlend(fg, base), base);

void main() {
  // SPEC §1 bases: app bg, glass over land, active chip, worst case bare land.
  const bases = [Palette.bg, Palette.bgRaised, Color(0xFF262B32), Palette.mapLand];

  test('SPEC §1 contrast: text >= 4.5, large tail and icons >= 3.0 on every base', () {
    for (final b in bases) {
      for (final c in [Palette.ink, Palette.ink2, Palette.ink3, Palette.been, Palette.lived, Palette.wishlist, Palette.danger]) {
        expect(over(c, b), greaterThanOrEqualTo(4.5), reason: '$c on $b');
      }
      expect(over(Palette.inkTail, b), greaterThanOrEqualTo(3.0), reason: 'inkTail on $b');
      expect(over(Palette.online, b), greaterThanOrEqualTo(3.0), reason: 'online on $b');
    }
    expect(over(Palette.onPrimary, Palette.ink), greaterThanOrEqualTo(4.5)); // primary button label
  });

  test('concentricRadius follows the nested-corner rules', () {
    expect(concentricRadius(32, 6), 26); // pill highlight: concentric
    expect(concentricRadius(16, 4), 12); // toggle thumb
    expect(concentricRadius(28, 10), 14); // 6 < gap < 24: half the outer radius
    expect(concentricRadius(28, 24, own: 999), 999); // large gap: own radius
    expect(concentricRadius(20, 14, own: 8), 8); // gap >= 2x concentric (6): own radius
    expect(concentricRadius(4, 6), 0); // never negative
  });

  test('theme is dark only, Outfit, glass colours', () {
    final t = buildTheme();
    expect(t.brightness, Brightness.dark);
    expect(t.scaffoldBackgroundColor, Palette.bg);
    expect(t.textTheme.bodyLarge!.fontFamily, 'Outfit');
    expect(t.textTheme.titleLarge!.fontFamily, 'Outfit');
    expect(AppType.family, 'Outfit');
    // Compatibility layer: the light names map to the dark set.
    expect(identical(AppColors.forBrightness(Brightness.light), AppColors.dark), isTrue);
    expect(buildTheme(Brightness.light).brightness, Brightness.dark);
  });

  test('status: SPEC §2 colours and Phosphor icons; unmarked has none', () {
    expect(StatusStyle.of(StatusKind.been).color(Brightness.dark), Palette.been);
    expect(StatusStyle.of(StatusKind.lived).color(Brightness.light), Palette.lived);
    expect(StatusStyle.of(StatusKind.wishlist).icon, Ph.star);
    expect(StatusStyle.of(StatusKind.been).icon!.fontFamily, 'PhosphorLight');
    expect(StatusStyle.of(StatusKind.unmarked).icon, isNull);
  });

  test('type scale: two weights for text and numerals, tabular numerals', () {
    expect(TextStyles.numeralXl.fontWeight, FontWeight.w200);
    expect(TextStyles.body.fontWeight, FontWeight.w400);
    expect(TextStyles.button.fontWeight, FontWeight.w500);
    expect(TextStyles.numeralLg.fontFeatures, contains(const FontFeature.tabularFigures()));
    expect(TextStyles.body.fontSize, 16);
  });

  test('MapFill.dotClass sizes small countries (width in degrees)', () {
    expect(MapFill.dotClass(0.24), 2); // Singapore: tiny
    expect(MapFill.dotClass(0.71), 1); // Luxembourg: small
    expect(MapFill.dotClass(2.5), 0); // Belgium: medium
    expect(MapFill.dotClass(10), isNull); // France: no dot
  });
}
