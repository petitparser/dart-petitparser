import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  const buffer = 'a\nb';
  test('lineAndColumnOf (deprecated)', () {
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('', 0)).deepEquals([1, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(buffer, 0)).deepEquals([1, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(buffer, 1)).deepEquals([1, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(buffer, 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(buffer, 3)).deepEquals([2, 2]);
  });
  test('lineAndColumnOf (newlines, deprecated)', () {
    const multiline = '1\r12\r\n123\n1234';
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 0)).deepEquals([1, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 1)).deepEquals([1, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 4)).deepEquals([2, 3]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 5)).deepEquals([2, 4]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 6)).deepEquals([3, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 9)).deepEquals([3, 4]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 10)).deepEquals([4, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf(multiline, 14)).deepEquals([4, 5]);
  });
  test('lineAndColumnOf (boundaries, deprecated)', () {
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\nb', -1)).deepEquals([1, 0]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\nb', 2)).deepEquals([1, 3]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\nb', 3)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\nb', 10)).deepEquals([2, 8]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r', 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\n', 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('\r\n\r\n', 0)).deepEquals([1, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('\r\n\r\n', 1)).deepEquals([1, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('\r\n\r\n', 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('\r\n\r\n', 3)).deepEquals([2, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('\r\n\r\n', 4)).deepEquals([3, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\r\nb', 1)).deepEquals([1, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\r\nb', 2)).deepEquals([2, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\r\nb', 3)).deepEquals([2, 2]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\r\nb', 4)).deepEquals([3, 1]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\n', 2)).deepEquals([1, 3]);
    // ignore: deprecated_member_use_from_same_package
    check(Token.lineAndColumnOf('a\r\n', 3)).deepEquals([2, 1]);
  });
  test('positionString (deprecated)', () {
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString('', 0)).equals('1:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(buffer, 0)).equals('1:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(buffer, 1)).equals('1:2');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(buffer, 2)).equals('2:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(buffer, 3)).equals('2:2');
  });
  test('positionString (newlines, deprecated)', () {
    const multiline = '1\r12\r\n123\n1234';
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(multiline, 0)).equals('1:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(multiline, 2)).equals('2:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(multiline, 6)).equals('3:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(multiline, 10)).equals('4:1');
    // ignore: deprecated_member_use_from_same_package
    check(Token.positionString(multiline, 14)).equals('4:5');
  });
  test('newlineParser (deprecated)', () {
    // ignore: deprecated_member_use_from_same_package
    final parser = Token.newlineParser();
    check(parser).parse('\n').isSuccess.isAtEnd;
    check(parser).parse('\r\n').isSuccess.isAtEnd;
    check(parser).parse('\r').isSuccess.isAtEnd;
  });
}
