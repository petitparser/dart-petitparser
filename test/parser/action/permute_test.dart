import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().star().permute([-1, 1]));
  test('from start', () {
    final parser = digit().seq(letter()).permute([1, 0]);
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', '1']);
    check(parser).parse('2b').isSuccess
      ..isAtEnd
      ..value.deepEquals(['b', '2']);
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
    final parser = digit().seq(letter()).permute([-1, 0]);
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', '1']);
    check(parser).parse('2b').isSuccess
      ..isAtEnd
      ..value.deepEquals(['b', '2']);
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
  test('repeated', () {
    final parser = digit().seq(letter()).permute([1, 1]);
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'a']);
    check(parser).parse('2b').isSuccess
      ..isAtEnd
      ..value.deepEquals(['b', 'b']);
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
  test('equality and immutability', () {
    final indexes = [1, 0];
    final parser = digit().seq(letter()).permute(indexes);
    indexes[0] = 0;
    check(parser).parse('1a').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', '1']);
    check(parser)
      ..isDeepEqualTo(digit().seq(letter()).permute([1, 0]))
      ..not(.it()..isDeepEqualTo(digit().seq(letter()).permute([0, 1])));
  });
}
