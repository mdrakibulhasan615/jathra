// T-004 Part C: credit text is built from SOURCES.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/map/area_credit.dart';

void main() {
  test('areaCreditFrom names every source and licence', () {
    final sources = jsonDecode(File('assets/geo/SOURCES.json').readAsStringSync())
        as Map<String, Object?>;
    final text = areaCreditFrom(sources);
    for (final s in const [
      'simplified', 'derived', 'citypopulation.de', 'GeoNames',
      'Natural Earth', 'CC BY 3.0', 'CC BY 4.0',
    ]) {
      expect(text, contains(s));
    }
    expect(text, isNot(contains('TODO')));
  });
}
