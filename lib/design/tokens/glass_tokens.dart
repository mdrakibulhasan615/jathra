import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'status.dart' show StatusKind;

/// Dark liquid-glass tokens (D20). `wayfinder/glass-redesign/SPEC.md` explains each value.
abstract final class Palette {
  // Backgrounds (dark only).
  static const bg = Color(0xFF0B0D10); // app background, glass tint
  static const bgRaised = Color(0xFF14181D); // opaque surface (fallback, lists without map)
  static const mapWater = Color(0xFF0E1116);
  static const mapLand = Color(0xFF2A313B);

  // Text and icons: one ink, four levels (alpha on #F4F6F8).
  static const ink = Color(0xFFF4F6F8); // primary, 12.1:1 on worst glass
  static const ink2 = Color(0xB8F4F6F8); // 72%: secondary text, 7.1:1
  static const ink3 = Color(0x8CF4F6F8); // 55%: small labels, 4.8:1 (min for text)
  static const inkTail = Color(0x66F4F6F8); // 40%: dimmed numeral tail, large text only, 3.3:1
  static const inkDisabled = Color(0x61F4F6F8); // 38%: disabled, no contrast rule

  // Glass fills and rims (white alpha on top of the glass body).
  static const fillHover = Color(0x0FFFFFFF); // 6%: pressed list row
  static const fillSecondary = Color(0x1AFFFFFF); // 10%: secondary button
  static const fillActive = Color(0x24FFFFFF); // 14%: active chip, pill highlight ("lighter glass")
  static const rim = Color(0x33FFFFFF); // 20%: hairline border on chips and inner controls
  static const rimStrong = Color(0x66FFFFFF); // 40%: active chip rim, dashed ring
  static const focus = Color(0xE6F4F6F8); // 90%: focus ring
  static const scrim = Color(0x99000000); // 60% black behind dialogs

  // Status: Been / Lived / Wishlist. Tuned for dark glass (SPEC §1).
  static const been = Color(0xFF6CC0F0); // check-circle, solid fill
  static const lived = Color(0xFF3DD6A3); // house, hatch
  static const wishlist = Color(0xFFF2A93B); // star, dots
  static const unmarked = Color(0xFF8A93A3);

  // Signals. Orange = Wishlist hue = warning accent (one accent only).
  static const warning = wishlist;
  static const danger = Color(0xFFFF7A6B); // destructive text and icon, 5.2:1
  static const online = Color(0xFF4ADE80); // status dot "Online"
  static const onPrimary = bg; // text on the solid ink primary button
}

/// Spacing (dp). 4 dp steps.
abstract final class Gap {
  static const x1 = 4.0, x2 = 8.0, x3 = 12.0, x4 = 16.0, x5 = 20.0, x6 = 24.0, x8 = 32.0, x10 = 40.0, x14 = 56.0;
  static const edge = 16.0; // screen edge inset
  static const tap = 48.0; // minimum touch target
  static const maxContent = 640.0; // max width of a page column and a sheet

  /// Page edge inset: [edge], and 24 from 600 dp wide.
  static double edgeFor(double width) => width >= 600 ? x6 : edge;
}

/// Corner radii (dp). Nested corners: [concentricRadius].
abstract final class Corners {
  static const xs = 8.0, sm = 12.0, md = 16.0, lg = 24.0, card = 28.0, sheet = 32.0;
  static const full = 999.0; // pill and circle: half the height
}

/// Nested corners (SPEC §4). The gap between the edges is [padding]; a border counts as padding.
/// - padding <= 6: concentric, inner = outer - padding.
/// - 6 < padding < 24: half the outer radius.
/// - padding >= 24, or a gap of 2x the concentric radius or more: the inner element keeps [own].
double concentricRadius(double outer, double padding, {double own = Corners.sm}) {
  final inner = math.max(0.0, outer - padding);
  if (padding >= 24 || (inner > 0 && padding >= 2 * inner)) return own;
  if (padding <= 6) return inner;
  return outer / 2;
}

/// Drop shadows. Only on opaque content inside glass (photo cards), never on the glass itself.
abstract final class Shadows {
  static const card = [BoxShadow(color: Color(0x73000000), blurRadius: 24, offset: Offset(0, 12))];
}

/// Line widths (dp).
abstract final class Line {
  static const hairline = 1.0; // rims, dividers
  static const icon = 1.5; // Phosphor Light stroke at 24 dp (fixed by the font)
  static const ring = 1.0; // dashed range ring
  static const border = 0.8; // country borders on the map
  static const route = 2.0; // white route line (solid = travelled, dashed = planned)
  static const focus = 2.0;
}

/// Status fills on the map by zoom (T-023). The same numbers on MapLibre (flat) and Mapbox (globe).
/// World zoom is about 0-2: a country like Luxembourg is 1-3 px, so a pattern cannot show there.
/// Below [zSolid] every status is a strong solid tint (small countries still read as marked).
/// From [zSolid] to [zSolid] + 1 the tint fades to its high-zoom value and the pattern fades in
/// over 0.5 zoom. At [zLarge] the pattern switches to the large tile.
abstract final class MapFill {
  static const zSolid = 3.0;
  static const zLarge = 5.0;
  static const patternFade = 0.5; // pattern opacity goes 0 -> [pattern] over this zoom range

  /// Tint opacity at zoom <= [zSolid]. Same for all statuses: at world zoom the colour carries it.
  static const tintLow = 0.85;

  /// Tint opacity at zoom >= [zSolid] + 1. Been has no pattern, so its tint stays stronger.
  static const tintHighBeen = 0.55, tintHighPattern = 0.30;
  static double tintHigh(StatusKind k) => k == StatusKind.been ? tintHighBeen : tintHighPattern;

  /// Opacity of the pattern layer (lines and dots are drawn at full status colour in the tile).
  static const pattern = 0.9;

  /// Pattern tile sizes in dp. Build the image at dp x device pixel ratio and register it with that ratio.
  /// Small = finer pattern for mid zoom; large = open pattern when a country fills the screen.
  static const tileSmall = 16, tileLarge = 24;

  /// Country borders: thin solid white (SPEC §4 Line.border).
  static const borderColor = Color(0xFFFFFFFF);
  static const borderWidth = Line.border;
  static const borderOpacity = 0.6;

  /// Dark ring of the share card tiny-country dots: reads over white borders and any basemap.
  static const dotStrokeColor = Palette.bg;
}

/// Durations and curves (SPEC §8, D-006). Every duration goes through [Motion.of].
abstract final class Motion {
  static const press = Duration(milliseconds: 120);
  static const base = Duration(milliseconds: 200); // chip, toggle, state change, page dim
  static const sheet = Duration(milliseconds: 300); // sheet open, pill highlight
  static const exit = Duration(milliseconds: 200); // exits ~65% of enters
  static const reduced = Duration(milliseconds: 120); // reduce-motion cross-fade
  static const ease = Curves.easeOutCubic;
  static const pressScale = 0.97;

  // Box entry (D-006 "Admin Dashboard" reel): box first, content just after, small overshoot.
  static const entrance = Duration(milliseconds: 280);
  static const stagger = Duration(milliseconds: 80);
  static const entranceCurve = Curves.easeOutBack;

  // Photo fan (T-031): card glides to centre, fast start, long soft settle.
  static const fan = Duration(milliseconds: 700);
  static const fanCurve = Cubic(0.22, 1, 0.36, 1);
  static const fanJiggle = Cubic(0.22, 1.5, 0.36, 1); // same feel, ~4% overshoot then settle (deck expand/collapse)

  /// Reduce motion turns every duration to 0.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : d;
}

/// Type scale: Outfit 200-500. Two weights per view: 200 numerals, 400 text (500 only on button labels).
abstract final class TextStyles {
  static const family = 'Outfit';
  static const _tab = [FontFeature.tabularFigures()];
  static const numeralXl = TextStyle(fontFamily: family, fontSize: 64, fontWeight: FontWeight.w200, height: 1.0, letterSpacing: -1.5, color: Palette.ink, fontFeatures: _tab);
  static const numeralLg = TextStyle(fontFamily: family, fontSize: 40, fontWeight: FontWeight.w200, height: 1.05, letterSpacing: -0.8, color: Palette.ink, fontFeatures: _tab);
  static const numeralMd = TextStyle(fontFamily: family, fontSize: 28, fontWeight: FontWeight.w200, height: 1.1, color: Palette.ink, fontFeatures: _tab);
  static const title = TextStyle(fontFamily: family, fontSize: 22, fontWeight: FontWeight.w300, height: 1.25, color: Palette.ink);
  static const pageTitle = TextStyle(fontFamily: family, fontSize: 28, fontWeight: FontWeight.w300, height: 1.2, color: Palette.ink);
  static const headline = TextStyle(fontFamily: family, fontSize: 18, fontWeight: FontWeight.w400, height: 1.3, color: Palette.ink);
  static const body = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w400, height: 1.45, color: Palette.ink);
  static const bodySm = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w400, height: 1.4, color: Palette.ink2);
  static const label = TextStyle(fontFamily: family, fontSize: 12, fontWeight: FontWeight.w400, height: 1.3, letterSpacing: 1.2, color: Palette.ink3);
  static const button = TextStyle(fontFamily: family, fontSize: 16, fontWeight: FontWeight.w500, height: 1.2, color: Palette.ink);
  static const chip = TextStyle(fontFamily: family, fontSize: 14, fontWeight: FontWeight.w400, height: 1.2, color: Palette.ink);

  /// Large numerals and pill labels grow at most 1.3x; above that they would wrap (D-003).
  static TextScaler capped(BuildContext context) => MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
}

/// Icon sizes. Icons scale with text: use [IconSize.scaled].
abstract final class IconSize {
  static const sm = 16.0, md = 20.0, lg = 24.0;

  /// Row and chip icons follow the text scale (max 2x); icons in fixed controls pass max 1.3.
  static double scaled(BuildContext context, double size, {double max = 2.0}) =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: max).scale(size);
}

/// Phosphor Light glyphs (MIT). Codepoints from phosphor_flutter 2.1.0.
abstract final class Ph {
  static const _f = 'PhosphorLight';
  static const magnifyingGlass = IconData(0xe30c, fontFamily: _f);
  static const stack = IconData(0xe466, fontFamily: _f);
  static const crosshair = IconData(0xe1d6, fontFamily: _f);
  static const plus = IconData(0xe3d4, fontFamily: _f);
  static const minus = IconData(0xe32a, fontFamily: _f);
  static const mapTrifold = IconData(0xe31a, fontFamily: _f);
  static const chartBar = IconData(0xe150, fontFamily: _f);
  static const gearSix = IconData(0xe272, fontFamily: _f);
  static const checkCircle = IconData(0xe184, fontFamily: _f);
  static const house = IconData(0xe2c2, fontFamily: _f);
  static const star = IconData(0xe46a, fontFamily: _f);
  static const arrowUpRight = IconData(0xe092, fontFamily: _f);
  static const warning = IconData(0xe4e0, fontFamily: _f);
  static const x = IconData(0xe4f6, fontFamily: _f);
  static const caretRight = IconData(0xe13a, fontFamily: _f);
  static const globe = IconData(0xe288, fontFamily: _f);
  static const mountains = IconData(0xe7ae, fontFamily: _f);
  static const cloudArrowUp = IconData(0xe1ae, fontFamily: _f);
  static const trash = IconData(0xe4a6, fontFamily: _f);
  static const shareNetwork = IconData(0xe408, fontFamily: _f);
  static const navigationArrow = IconData(0xeade, fontFamily: _f);
  static const airplaneTilt = IconData(0xe5d6, fontFamily: _f);
  static const arrowLeft = IconData(0xe058, fontFamily: _f);
  static const warningCircle = IconData(0xe4e2, fontFamily: _f);
  static const hourglass = IconData(0xe2b2, fontFamily: _f);
  static const info = IconData(0xe2ce, fontFamily: _f);
  static const listPlus = IconData(0xe2f8, fontFamily: _f);
  static const qrCode = IconData(0xe3e6, fontFamily: _f);
  static const camera = IconData(0xe10e, fontFamily: _f);
  // T-011 account and sync.
  static const googleLogo = IconData(0xe292, fontFamily: _f);
  static const signOut = IconData(0xe42a, fontFamily: _f);
  static const userCircle = IconData(0xe4c4, fontFamily: _f);
  static const lock = IconData(0xe2fa, fontFamily: _f); // T-037 (codepoint from Phosphor css, not yet seen on device)
  static const cloudCheck =IconData(0xe1b0, fontFamily: _f);
  static const cloudSlash = IconData(0xe1b6, fontFamily: _f);
  static const cloudWarning = IconData(0xea98, fontFamily: _f);
  static const arrowsClockwise = IconData(0xe094, fontFamily: _f);
  static const eye = IconData(0xe220, fontFamily: _f);
  static const eyeSlash = IconData(0xe224, fontFamily: _f);
  // T-035 Mountains.
  static const funnelSimple = IconData(0xe268, fontFamily: _f);
  // T-036 Mountain page.
  static const dotsThree = IconData(0xe1fe, fontFamily: _f);
  static const flag = IconData(0xe244, fontFamily: _f);
  static const trophy = IconData(0xe67e, fontFamily: _f);
  static const caretDown = IconData(0xe136, fontFamily: _f);
  static const pencilSimple = IconData(0xe3b4, fontFamily: _f);
  // T-045 Friends.
  static const users = IconData(0xe4d6, fontFamily: _f);
}
