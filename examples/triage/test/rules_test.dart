// The example keeps the rules of the agent guide.
import 'package:featherline_check/rules.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no rule of the guide is broken', () {
    expect(checkRules('.').map((Finding f) => '$f').toList(), isEmpty);
  });
}
