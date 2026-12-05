import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().starLazy(digit()));
  test('star', () {
    final parser = word().starLazy(digit());
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(parser).parse('ab').isFailure
      ..position.equals(2)
      ..message.equals('digit expected');
    check(parser).parse('1').isSuccess
      ..isAtStart
      ..value.isEmpty;
    check(parser).parse('a1').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab1').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc1').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('12').isSuccess
      ..isAtStart
      ..value.isEmpty;
    check(parser).parse('a12').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab12').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc12').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('123').isSuccess
      ..isAtStart
      ..value.isEmpty;
    check(parser).parse('a123').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab123').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc123').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
  });
  test('plus', () {
    final parser = word().plusLazy(digit());
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(parser).parse('ab').isFailure
      ..position.equals(2)
      ..message.equals('digit expected');
    check(parser).parse('1').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(parser).parse('a1').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab1').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc1').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('12').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['1']);
    check(parser).parse('a12').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab12').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc12').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('123').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['1']);
    check(parser).parse('a123').isSuccess
      ..position.equals(1)
      ..value.deepEquals(['a']);
    check(parser).parse('ab123').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc123').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
  });
  test('repeat', () {
    final parser = word().repeatLazy(digit(), 2, 4);
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('letter or digit expected');
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('letter or digit expected');
    check(parser).parse('ab').isFailure
      ..position.equals(2)
      ..message.equals('digit expected');
    check(parser).parse('abc').isFailure
      ..position.equals(3)
      ..message.equals('digit expected');
    check(parser).parse('abcd').isFailure
      ..position.equals(4)
      ..message.equals('digit expected');
    check(parser).parse('abcde').isFailure
      ..position.equals(4)
      ..message.equals('digit expected');
    check(parser).parse('1').isFailure
      ..position.equals(1)
      ..message.equals('letter or digit expected');
    check(parser).parse('a1').isFailure
      ..position.equals(2)
      ..message.equals('digit expected');
    check(parser).parse('ab1').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc1').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('abcd1').isSuccess
      ..position.equals(4)
      ..value.deepEquals(['a', 'b', 'c', 'd']);
    check(parser).parse('abcde1').isFailure
      ..position.equals(4)
      ..message.equals('digit expected');
    check(parser).parse('12').isFailure
      ..position.equals(2)
      ..message.equals('digit expected');
    check(parser).parse('a12').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', '1']);
    check(parser).parse('ab12').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc12').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('abcd12').isSuccess
      ..position.equals(4)
      ..value.deepEquals(['a', 'b', 'c', 'd']);
    check(parser).parse('abcde12').isFailure
      ..position.equals(4)
      ..message.equals('digit expected');
    check(parser).parse('123').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['1', '2']);
    check(parser).parse('a123').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', '1']);
    check(parser).parse('ab123').isSuccess
      ..position.equals(2)
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('abc123').isSuccess
      ..position.equals(3)
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('abcd123').isSuccess
      ..position.equals(4)
      ..value.deepEquals(['a', 'b', 'c', 'd']);
    check(parser).parse('abcde123').isFailure
      ..position.equals(4)
      ..message.equals('digit expected');
  });
  test('repeat unbounded', () {
    final input = List.filled(100000, 'a');
    final parser = word().repeatLazy(digit(), 2, unbounded);
    check(parser).parse('${input.join()}1111').isSuccess
      ..position.equals(input.length)
      ..value.deepEquals(input);
  });
  test('infinite loop', () {
    final inner = epsilon(), limiter = failure<void>();
    check(() => inner.starLazy(limiter).parse(''))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.starLazy(limiter).fastParseOn('', 0))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.plusLazy(limiter).parse(''))
        .throwsAssertionError(message: '$inner must always consume');
    check(() => inner.plusLazy(limiter).fastParseOn('', 0))
        .throwsAssertionError(message: '$inner must always consume');
  }, skip: !hasAssertionsEnabled());
  test('empty list isolation on zero matches', () {
    final lazy = char('a').starLazy(digit());
    final l1 = lazy.parse('1').value;
    l1.add('x');
    check(lazy.parse('1').value).isEmpty;
  });
  test('min > 0 failures', () {
    check(char('a').plusLazy(digit())).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(char('a').repeatLazy(digit(), 2, 3)).parse('a1').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
  });
}
