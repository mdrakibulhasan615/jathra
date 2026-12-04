import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Brightness, Color;
import 'package:summit_tracker/app/map/country_layer.dart';
import 'package:summit_tracker/app/map/status_colors.dart';

void main() {
  group('iso3Of', () {
    test('uses ISO_A3 when valid', () {
      expect(
        iso3Of({'ISO_A3': 'DEU', 'ISO_A3_EH': 'XXX', 'ADM0_A3': 'YYY'}),
        'DEU',
      );
    });
    test('France and Norway (-99) fall back to ADM0_A3', () {
      expect(
        iso3Of({'ISO_A3': '-99', 'ISO_A3_EH': 'FRA', 'ADM0_A3': 'FRA'}),
        'FRA',
      );
      expect(
        iso3Of({'ISO_A3': '-99', 'ISO_A3_EH': 'NOR', 'ADM0_A3': 'NOR'}),
        'NOR',
      );
    });
    test('Kosovo falls back to ADM0_A3', () {
      expect(
        iso3Of({'ISO_A3': '-99', 'ISO_A3_EH': '-99', 'ADM0_A3': 'KOS'}),
        'KOS',
      );
    });
    test('ISO_A3_EH is skipped (50m: Indian Ocean Ter. is not AUS)', () {
      expect(
        iso3Of({'ISO_A3': '-99', 'ISO_A3_EH': 'AUS', 'ADM0_A3': 'IOA'}),
        'IOA',
      );
    });
    test('no usable code gives null', () {
      expect(iso3Of({'ISO_A3': '-99'}), isNull);
      expect(iso3Of({}), isNull);
    });
  });

  test('bundled 50m asset: every feature gets a unique iso3', () {
    final raw = File(countries50mAsset).readAsStringSync();
    final before = (jsonDecode(raw)['features'] as List).length;
    final prepared = prepareCountries(raw);
    // ignore: avoid_print
    print('prepared 50m size: ${prepared.length} bytes (raw ${raw.length})');
    final out = jsonDecode(prepared) as Map<String, Object?>;
    final codes = [
      for (final f in out['features'] as List) f['properties']['iso3'] as String,
    ];
    expect(codes.length, before);
    expect(codes.toSet().length, codes.length);
    expect(codes, containsAll(['FRA', 'NOR', 'MYS', 'IDN', 'RUS', 'FJI']));
    expect(codes, isNot(contains('-99')));
    expect(codes, containsAll(['KOS', 'CYN', 'SOL', 'IOA', 'ATC', 'AUS']));
  });

  test('fillOpacityExpression (area fill; countries use tintOpacityByZoom): only marked fill, unmarked is transparent', () {
    expect(fillOpacityExpression({}), ['literal', 0]);
    expect(fillOpacityExpression({'FRA': Status.unmarked}), ['literal', 0]);
    expect(
      fillOpacityExpression({
        'NOR': Status.been,
        'DEU': Status.unmarked,
        'FRA': Status.wishlist,
        'MYS': Status.lived,
      }),
      [
        'match',
        ['get', 'iso3'],
        ['FRA', 'MYS', 'NOR'],
        countriesOpacity,
        0,
      ],
    );
  });

  test('mapLibreOpacity: 0.8 on light land, shared 0.6 on dark', () {
    expect(mapLibreOpacity(Brightness.light), 0.8);
    expect(mapLibreOpacity(Brightness.dark), countriesOpacity);
    expect(fillOpacityExpression({'FRA': Status.been}, 0.8), [
      'match',
      ['get', 'iso3'],
      ['FRA'],
      0.8,
      0,
    ]);
  });

  group('fillColorExpression', () {
    const b = Brightness.light;
    final unmarked = hexOf(statusColor(Status.unmarked, b));

    test('no statuses gives a constant colour', () {
      expect(fillColorExpression({}, b), ['to-color', unmarked]);
      expect(fillColorExpression({'FRA': Status.unmarked}, b), [
        'to-color',
        unmarked,
      ]);
    });

    test(
      'one match on iso3, grouped and sorted per status, unmarked default',
      () {
        final expr = fillColorExpression({
          'NOR': Status.been,
          'FRA': Status.been,
          'MYS': Status.lived,
          'DEU': Status.unmarked,
        }, b);
        expect(expr, [
          'match',
          ['get', 'iso3'],
          ['FRA', 'NOR'],
          hexOf(statusColor(Status.been, b)),
          ['MYS'],
          hexOf(statusColor(Status.lived, b)),
          unmarked,
        ]);
      },
    );

    test('dark theme uses dark tokens', () {
      final expr = fillColorExpression({
        'JPN': Status.wishlist,
      }, Brightness.dark);
      expect(expr[3], hexOf(statusColor(Status.wishlist, Brightness.dark)));
      expect(expr.last, hexOf(statusColor(Status.unmarked, Brightness.dark)));
    });
  });

  test('hexOf drops alpha and pads', () {
    expect(hexOf(const Color(0xFF0072B2)), '#0072B2');
    expect(hexOf(const Color(0x80000A0B)), '#000A0B');
  });
}
