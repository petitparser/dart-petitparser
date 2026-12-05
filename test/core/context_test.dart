import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  const buffer = 'a\nc';
  const context = Context(buffer, 0);
  test('properties', () {
    check(context)
      ..buffer.equals(buffer)
      ..isAtStart;
    check(context.location).equals((line: 1, column: 1));
    check(context.toPositionString()).equals('1:1');
    check(context.toString())
        .isCustomToString(name: 'Context', rest: ['[1:1]']);
  });
}
