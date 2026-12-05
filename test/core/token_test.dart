import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  const tokenBuffer = '1\r12\r\n123\n1234';
  final tokenParser = any().map((value) => value.codeUnitAt(0)).token().star();
  final result = tokenParser.parse(tokenBuffer).value;
  test('value', () {
    final expected = [49, 13, 49, 50, 13, 10, 49, 50, 51, 10, 49, 50, 51, 52];
    check(result.map((token) => token.value)).deepEquals(expected);
  });
  test('buffer', () {
    final expected = List.filled(tokenBuffer.length, tokenBuffer);
    check(result.map((token) => token.buffer)).deepEquals(expected);
  });
  test('start', () {
    final expected = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13];
    check(result.map((token) => token.start)).deepEquals(expected);
  });
  test('stop', () {
    final expected = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14];
    check(result.map((token) => token.stop)).deepEquals(expected);
  });
  test('length', () {
    final expected = List.filled(tokenBuffer.length, 1);
    check(result.map((token) => token.length)).deepEquals(expected);
  });
  test('startLocation', () {
    const expected = [
      (line: 1, column: 1),
      (line: 1, column: 2),
      (line: 2, column: 1),
      (line: 2, column: 2),
      (line: 2, column: 3),
      (line: 2, column: 4),
      (line: 3, column: 1),
      (line: 3, column: 2),
      (line: 3, column: 3),
      (line: 3, column: 4),
      (line: 4, column: 1),
      (line: 4, column: 2),
      (line: 4, column: 3),
      (line: 4, column: 4),
    ];
    check(result.map((token) => token.startLocation)).deepEquals(expected);
  });
  test('stopLocation', () {
    const expected = [
      (line: 1, column: 2),
      (line: 2, column: 1),
      (line: 2, column: 2),
      (line: 2, column: 3),
      (line: 2, column: 4),
      (line: 3, column: 1),
      (line: 3, column: 2),
      (line: 3, column: 3),
      (line: 3, column: 4),
      (line: 4, column: 1),
      (line: 4, column: 2),
      (line: 4, column: 3),
      (line: 4, column: 4),
      (line: 4, column: 5),
    ];
    check(result.map((token) => token.stopLocation)).deepEquals(expected);
  });
  test('line (deprecated)', () {
    final expected = [1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4];
    // ignore: deprecated_member_use_from_same_package
    check(result.map((token) => token.line)).deepEquals(expected);
  });
  test('column (deprecated)', () {
    final expected = [1, 2, 1, 2, 3, 4, 1, 2, 3, 4, 1, 2, 3, 4];
    // ignore: deprecated_member_use_from_same_package
    check(result.map((token) => token.column)).deepEquals(expected);
  });
  test('input', () {
    final expected = [
      '1',
      '\r',
      '1',
      '2',
      '\r',
      '\n',
      '1',
      '2',
      '3',
      '\n',
      '1',
      '2',
      '3',
      '4',
    ];
    check(result.map((token) => token.input)).deepEquals(expected);
  });
  group('join', () {
    test('normal', () {
      final joined = Token.join(result);
      check(joined).isA<Token<List<int>>>()
        ..value.deepEquals([
          49,
          13,
          49,
          50,
          13,
          10,
          49,
          50,
          51,
          10,
          49,
          50,
          51,
          52,
        ])
        ..buffer.equals(tokenBuffer)
        ..start.equals(0)
        ..stop.equals(tokenBuffer.length);
    });
    test('reverse order', () {
      final joined = Token.join(result.reversed);
      check(joined).isA<Token<List<int>>>()
        ..value.deepEquals([
          52,
          51,
          50,
          49,
          10,
          51,
          50,
          49,
          10,
          13,
          50,
          49,
          13,
          49,
        ])
        ..buffer.equals(tokenBuffer)
        ..start.equals(0)
        ..stop.equals(tokenBuffer.length);
    });
    test('empty', () {
      check(() => Token.join([])).throws<ArgumentError>();
    });
    test('different buffer', () {
      const token = [Token(12, '12', 0, 2), Token(32, '32', 0, 2)];
      check(() => Token.join(token)).throws<ArgumentError>();
    });
  });
  test('map', () {
    const token = Token('42', ' 42 ', 1, 3);
    final mapped = token.map(int.parse);
    check(mapped)
      ..value.equals(42)
      ..buffer.equals(' 42 ')
      ..start.equals(1)
      ..stop.equals(3);
  });
  test('assertions', () {
    check(() => Token('a', 'abc', -1, 1)).throws<AssertionError>();
    check(() => Token('a', 'abc', 2, 1)).throws<AssertionError>();
    check(() => Token('a', 'abc', 0, 4)).throws<AssertionError>();
  }, skip: !hasAssertionsEnabled());
  test('unique', () {
    check({...result}).length.equals(result.length);
  });
  test('equals', () {
    for (var i = 0; i < result.length; i++) {
      for (var j = 0; j < result.length; j++) {
        if (i == j) {
          check(result[i]).equals(result[j]);
          check(result[i].hashCode).equals(result[j].hashCode);
        } else {
          check(result[i]).not(.it()..equals(result[j]));
          check(result[i].hashCode).not(.it()..equals(result[j].hashCode));
        }
      }
    }
  });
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
