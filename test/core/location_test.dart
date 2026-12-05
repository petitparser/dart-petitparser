import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

void main() {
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
}
