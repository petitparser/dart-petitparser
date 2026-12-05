import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  final parser = predicate(3, (value) => value == 'foo', 'foo expected');
  checkParserInvariants(parser);
  test('success', () {
    check(parser).parse('foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
  });
  test('failure (predicate)', () {
    check(parser).parse('bar').isFailure
      ..isAtStart
      ..message.equals('foo expected');
  });
  test('failure (length)', () {
    check(parser).parse('fo').isFailure
      ..isAtStart
      ..message.equals('foo expected');
    check(predicate(3, (v) => true, 'a'))
      ..not(.it()..isDeepEqualTo(predicate(4, (v) => true, 'a')))
      ..not(.it()..isDeepEqualTo(predicate(3, (v) => true, 'b')));
  });
}
