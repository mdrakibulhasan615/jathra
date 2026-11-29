import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Future<ProcessResult> _check(String f) => Process.run('node',
    ['tool/geo/fetch_adm2.mjs', '--check-licence', 'test/fixtures/geo/$f']);

void main() {
  test('licence guard accepts CC BY 4.0', () async {
    expect((await _check('licence_ok.json')).exitCode, 0);
  });
  test('licence guard accepts CC BY 3.0 (developer OK)', () async {
    expect((await _check('licence_ok_3.json')).exitCode, 0);
  });
  test('licence guard rejects other licences', () async {
    final r = await _check('licence_bad.json');
    expect(r.exitCode, isNot(0));
    expect('${r.stderr}', isNot(contains('Cannot find module')));
    expect('${r.stderr}'.toLowerCase(), contains('licen'));
  });
}
