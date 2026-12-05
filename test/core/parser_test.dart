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
  test('isEqualTo with explicit seen set', () {
    final p1 = char('a') & char('b');
    final p2 = char('a') & char('b');
    final p3 = char('a') & char('c');
    final p4 = char('a') & char('b') & char('c');
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p2, <Parser>{})).isTrue;
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p3, <Parser>{})).isFalse;
    // ignore: deprecated_member_use_from_same_package
    check(p1.isEqualTo(p4, <Parser>{})).isFalse;
  });
  test('hasEqualChildren deprecated fallback', () {
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(char('a').hasEqualChildren(char('a'), <Parser>{})).isTrue;
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      (char('a') & char('b')).hasEqualChildren(
        char('a') & char('b'),
        <Parser>{},
      ),
    ).isTrue;
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      (char('a') & char('b')).hasEqualChildren(
        char('a') & char('c'),
        <Parser>{},
      ),
    ).isFalse;
    check(
      // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
      (char('a') & char('b')).hasEqualChildren(
        char('a') & char('b') & char('c'),
        <Parser>{},
      ),
    ).isFalse;
    final rec1 = undefined<Object>();
    rec1.set(char('a') & rec1);
    final rec2 = undefined<Object>();
    rec2.set(char('a') & rec2);
    final rec3 = undefined<Object>();
    rec3.set(char('b') & rec3);
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(rec1.hasEqualChildren(rec2, <Parser>{})).isTrue;
    // ignore: deprecated_member_use_from_same_package, invalid_use_of_protected_member
    check(rec1.hasEqualChildren(rec3, <Parser>{})).isFalse;
  });
  test('shared subparser DAG isEqualTo accuracy', () {
    final x = char('a').star();
    final y = char('a').star();
    final z = char('b').star();
    check(seq2(x, x)).isDeepEqualTo(seq2(y, y));
    check(seq2(x, x).isEqualTo(seq2(y, z))).isFalse;
    check(seq2(y, z).isEqualTo(seq2(x, x))).isFalse;
  });
}
