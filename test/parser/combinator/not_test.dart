import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().not());
  test('default', () {
    final parser = char('a').not(message: 'not "a" expected');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('not "a" expected');
    check(parser).parse('b').isSuccess
      ..isAtStart
      ..value.which(
        .it()
          ..isAtStart
          ..message.equals('"a" expected'),
      );
    check(parser).parse('').isSuccess
      ..isAtStart
      ..value.which(
        .it()
          ..isAtStart
          ..message.equals('"a" expected'),
      );
  });
  test('neg', () {
    final parser = digit().neg(message: 'no digit expected');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('no digit expected');
    check(parser).parse('9').isFailure
      ..isAtStart
      ..message.equals('no digit expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse(' ').isSuccess
      ..isAtEnd
      ..value.equals(' ');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(digit().not(message: 'a').isEqualTo(digit().not(message: 'b')))
        .isFalse;
  });
}
