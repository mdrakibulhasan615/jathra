import 'package:flutter_test/flutter_test.dart';
import 'package:summit_tracker/app/mountains/mountain_page_view.dart';

void main() {
  test('Jathra rank is bigger; all country ranks share one size', () {
    final s = rankSizer([1, 12], 7);
    expect(s(7, jathra: true), greaterThan(s(1, jathra: false)));
    expect(s(1, jathra: false), s(12, jathra: false));
  });
}
