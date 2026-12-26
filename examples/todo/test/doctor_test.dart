// The example's own Android and iOS files declare everything it uses.
import 'package:featherline_check/doctor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nothing is missing from the platform files', () {
    expect(findPlatformProblems('.').map((PlatformProblem p) => '$p').toList(), isEmpty);
  });
}
