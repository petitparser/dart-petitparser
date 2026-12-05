import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().star().pick(-1));
  test('from start', () {
    final parser = digit().seq(letter()).pick(1);
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('2b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('1').isFailure
      ..position.equals(1)
      ..message.equals('letter expected');
    check(parser).parse('12').isFailure
      ..position.equals(1)
      ..message.equals('letter expected');
  });
  test('from end', () {
    final parser = digit().seq(letter()).pick(-1);
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('2b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('1').isFailure
      ..position.equals(1)
      ..message.equals('letter expected');
    check(parser).parse('12').isFailure
      ..position.equals(1)
      ..message.equals('letter expected');
    check(parser)
      ..not(.it()..isDeepEqualTo(digit().seq(letter()).pick(0)))
      ..isDeepEqualTo(digit().seq(letter()).pick(-1));
  });
}
