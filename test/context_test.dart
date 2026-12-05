import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

void main() {
  const buffer = 'a\nc';
  const context = Context(buffer, 0);
  test('context', () {
    check(context)
      ..buffer.equals(buffer)
      ..isAtStart;
    check(context.location).equals((line: 1, column: 1));
    check(context.toPositionString()).equals('1:1');
    check(context.toString())
        .isCustomToString(name: 'Context', rest: ['[1:1]']);
  });
  group('success', () {
    test('default', () {
      final success = context.success('result');
      check(success)
        ..buffer.equals(buffer)
        ..isAtStart
        ..value.equals('result');
      check(success.location).equals((line: 1, column: 1));
      check(() => success.message).throws<UnsupportedError>();
      check(success.toString()).isCustomToString(
        name: 'Success',
        generic: '<String>',
        rest: ['[1:1]: result'],
      );
    });
    test('with position', () {
      final success = context.success('result', 2);
      check(success)
        ..buffer.equals(buffer)
        ..position.equals(2)
        ..value.equals('result');
      check(success.location).equals((line: 2, column: 1));
      check(() => success.message).throws<UnsupportedError>();
      check(success.toString()).isCustomToString(
        name: 'Success',
        generic: '<String>',
        rest: ['[2:1]: result'],
      );
    });
  });
  group('failure', () {
    test('default', () {
      final failure = context.failure('error');
      check(failure)
        ..buffer.equals(buffer)
        ..isAtStart
        ..message.equals('error');
      check(failure.location).equals((line: 1, column: 1));
      check(() => failure.value).throws<ParserException>()
        ..failure.identicalTo(failure)
        ..message.equals('error')
        ..offset.equals(0)
        ..source.identicalTo(buffer)
        ..stringRepresentation.isCustomToString(
          name: 'ParserException',
          rest: ['[1:1]: error'],
        );
      check(failure.toString())
          .isCustomToString(name: 'Failure', rest: ['[1:1]: error']);
    });
    test('with position', () {
      final failure = context.failure('error', 2);
      check(failure)
        ..buffer.equals(buffer)
        ..position.equals(2)
        ..message.equals('error');
      check(failure.location).equals((line: 2, column: 1));
      check(() => failure.value).throws<ParserException>()
        ..failure.identicalTo(failure)
        ..message.equals('error')
        ..offset.equals(2)
        ..source.identicalTo(buffer)
        ..stringRepresentation.isCustomToString(
          name: 'ParserException',
          rest: ['[2:1]: error'],
        );
      check(failure.toString())
          .isCustomToString(name: 'Failure', rest: ['[2:1]: error']);
    });
  });
  group('locationAt', () {
    const buffer = 'a\nb';
    test('basic', () {
      check(''.locationAt(0)).equals((line: 1, column: 1));
      check(buffer.locationAt(0)).equals((line: 1, column: 1));
      check(buffer.locationAt(1)).equals((line: 1, column: 2));
      check(buffer.locationAt(2)).equals((line: 2, column: 1));
      check(buffer.locationAt(3)).equals((line: 2, column: 2));
    });
    test('newlines', () {
      const multiline = '1\r12\r\n123\n1234';
      check(multiline.locationAt(0)).equals((line: 1, column: 1));
      check(multiline.locationAt(1)).equals((line: 1, column: 2));
      check(multiline.locationAt(2)).equals((line: 2, column: 1));
      check(multiline.locationAt(4)).equals((line: 2, column: 3));
      check(multiline.locationAt(5)).equals((line: 2, column: 4));
      check(multiline.locationAt(6)).equals((line: 3, column: 1));
      check(multiline.locationAt(9)).equals((line: 3, column: 4));
      check(multiline.locationAt(10)).equals((line: 4, column: 1));
      check(multiline.locationAt(14)).equals((line: 4, column: 5));
    });
    test('boundaries', () {
      check('a\r\nb'.locationAt(-1)).equals((line: 1, column: 0));
      check('a\r\nb'.locationAt(2)).equals((line: 1, column: 3));
      check('a\r\nb'.locationAt(3)).equals((line: 2, column: 1));
      check('a\r\nb'.locationAt(10)).equals((line: 2, column: 8));
      check('a\r'.locationAt(2)).equals((line: 2, column: 1));
      check('a\n'.locationAt(2)).equals((line: 2, column: 1));
      check('\r\n\r\n'.locationAt(0)).equals((line: 1, column: 1));
      check('\r\n\r\n'.locationAt(1)).equals((line: 1, column: 2));
      check('\r\n\r\n'.locationAt(2)).equals((line: 2, column: 1));
      check('\r\n\r\n'.locationAt(3)).equals((line: 2, column: 2));
      check('\r\n\r\n'.locationAt(4)).equals((line: 3, column: 1));
      check('a\r\r\nb'.locationAt(1)).equals((line: 1, column: 2));
      check('a\r\r\nb'.locationAt(2)).equals((line: 2, column: 1));
      check('a\r\r\nb'.locationAt(3)).equals((line: 2, column: 2));
      check('a\r\r\nb'.locationAt(4)).equals((line: 3, column: 1));
      check('a\r\n'.locationAt(2)).equals((line: 1, column: 3));
      check('a\r\n'.locationAt(3)).equals((line: 2, column: 1));
    });
    test('incremental', () {
      const multiline = '1\r12\r\n123\n1234';
      var loc = (line: 1, column: 1);
      for (var i = 0; i <= multiline.length; i++) {
        loc = multiline.locationAt(i, start: i == 0 ? 0 : i - 1, location: loc);
        check(loc).equals(multiline.locationAt(i));
      }
      // Past-EOF lookup resuming from end of string
      check(
        multiline.locationAt(
          multiline.length + 2,
          start: multiline.length,
          location: loc,
        ),
      ).equals(multiline.locationAt(multiline.length + 2));
      // Resuming mid-CRLF from `\r` (`offset = 4`, `(line: 2, column: 3)`)
      final atLf = multiline.locationAt(5);
      check(multiline.locationAt(6, start: 5, location: atLf))
          .equals(multiline.locationAt(6));
      // Same-line resume
      check(multiline.locationAt(13, start: 11, location: (line: 4, column: 2)))
          .equals((line: 4, column: 4));
    });
    test('invalid start throws RangeError', () {
      check(() => 'abc'.locationAt(2, start: -1)).throws<RangeError>();
      check(() => 'abc'.locationAt(1, start: 2)).throws<RangeError>();
      check(() => 'abc'.locationAt(10, start: 4)).throws<RangeError>();
      check(() => 'abc'.locationAt(-1, start: 1)).throws<RangeError>();
    });
  });
  group('token (deprecated)', () {
    const buffer = 'a\nb';
    test('lineAndColumnOf', () {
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
    test('lineAndColumnOf (newlines)', () {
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
    test('lineAndColumnOf (boundaries)', () {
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
    test('positionString', () {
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
    test('positionString (newlines)', () {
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
    test('newlineParser', () {
      // ignore: deprecated_member_use_from_same_package
      final parser = Token.newlineParser();
      check(parser).parse('\n').isSuccess.isAtEnd;
      check(parser).parse('\r\n').isSuccess.isAtEnd;
      check(parser).parse('\r').isSuccess.isAtEnd;
    });
  });
}
