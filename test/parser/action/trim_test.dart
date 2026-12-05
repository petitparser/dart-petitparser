import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().trim(char('a'), char('b')));
  test('default', () {
    final parser = char('a').trim();
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse(' a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a ').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse(' a ').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('  a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a  ').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('  a  ').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse(' b').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('  b').isFailure
      ..position.equals(2)
      ..message.equals('"a" expected');
  });
  test('custom both', () {
    final parser = char('a').trim(char('*'));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('*a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a*').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('*a*').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('**a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a**').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('**a**').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('*b').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('**b').isFailure
      ..position.equals(2)
      ..message.equals('"a" expected');
  });
  test('custom left and right', () {
    final parser = char('a').trim(char('*'), char('#'));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('*a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a#').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('*a#').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('**a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('a##').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('**a##').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('b').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('*b').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('**b').isFailure
      ..position.equals(2)
      ..message.equals('"a" expected');
    check(parser).parse('#a').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a*').isSuccess
      ..position.equals(1)
      ..value.equals('a');
  });
}
