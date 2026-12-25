import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().star());
  test('star', () {
    final parser = char('a').star();
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.isEmpty;
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a']);
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a']);
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a', 'a']);
  });
  test('plus', () {
    final parser = char('a').plus();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a']);
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a']);
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a', 'a']);
  });
  test('times', () {
    final parser = char('a').times(2);
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a']);
    check(parser).parse('aaa').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'a']);
  });
  test('repeat', () {
    final parser = char('a').repeat(2, 3);
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a']);
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a', 'a']);
    check(parser).parse('aaaa').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'a', 'a']);
  });
  test('repeat unbounded', () {
    final input = List.filled(100000, 'a');
    final parser = char('a').repeat(2, unbounded);
    check(parser).parse(input.join()).isSuccess
      ..isAtEnd
      ..value.deepEquals(input);
  });
  test('repeat erroneous', () {
    // ignore: petitparser_tools/invalid_repeat_bounds
    check(() => char('a').repeat(-1, 1))
        .throwsAssertionError(message: 'min must be at least 0, but got -1');
    // ignore: petitparser_tools/invalid_repeat_bounds
    check(() => char('a').repeat(2, 1))
        .throwsAssertionError(message: 'max must be at least 2, but got 1');
  }, skip: !hasAssertionsEnabled());
  test('infinite loop', () {
    final inner = epsilon();
    check(() => inner.star().parse(''))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.star().fastParseOn('', 0))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.plus().parse(''))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.plus().fastParseOn('', 0))
        .throwsAssertionError(message: '$inner must always consume');
  }, skip: !hasAssertionsEnabled());
  test('empty list isolation on zero matches', () {
    final possessive = char('a').star();
    final p1 = possessive.parse('').value;
    p1.add('x');
    check(possessive.parse('').value).isEmpty;
  });
}
