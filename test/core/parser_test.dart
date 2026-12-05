import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  test('parse()', () {
    final parser = char('a');
    check(parser.parse('a')).isSuccess;
    check(parser.parse('b')).isFailure;
  });
  test('parse (start)', () {
    final parser = char('b');
    check(parser.parse('abc', start: 0)).isFailure;
    check(parser.parse('abc', start: 1)).isSuccess;
    check(parser.parse('abc', start: 2)).isFailure;
    check(parser.parse('abc', start: 3)).isFailure;
  });
  test('start bounds validation', () {
    final parser = char('a');
    check(() => parser.parse('abc', start: -1)).throws<RangeError>();
    check(() => parser.parse('abc', start: 4)).throws<RangeError>();
  });
  test('parse, accept, and fastParseOn with non-zero start', () {
    void verifyOffset<R>(
      Parser<R> parser,
      String input,
      int start,
      int expectedEnd,
    ) =>
        check(parser)
            .parse(input, start: start)
            .isSuccess
            .position
            .equals(expectedEnd);

    verifyOffset(char('😀', unicode: true), 'xx😀y', 2, 4);
    verifyOffset(newline(), 'xx\r\ny', 2, 4);
    verifyOffset(string('AbC', ignoreCase: true), 'xxaBcy', 2, 5);
    verifyOffset(letter().plusString(), '12abc34', 2, 5);
    verifyOffset(letter().plusGreedy(digit()), '12abc3d', 2, 5);
    verifyOffset(letter().plusLazy(digit()), '12abc3d', 2, 5);
    verifyOffset(digit().plusSeparated(char(',')), 'xx1,2,3y', 2, 7);
    verifyOffset(letter().plus().trim(), 'xx  abc  y', 2, 9);
    verifyOffset(letter().plus().token(), '12abc34', 2, 5);
    verifyOffset(letter().plus().flatten(), '12abc34', 2, 5);
    verifyOffset(position(), 'abcd', 2, 2);
  });
}
