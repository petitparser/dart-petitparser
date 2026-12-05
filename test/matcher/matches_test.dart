import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

void main() {
  const input = 'a123b456';
  final parser = digit().seq(digit()).flatten();
  test('allMatches()', () {
    check(parser.allMatches(input)).deepEquals(['12', '45']);
  });
  test('allMatches(start: 3)', () {
    check(parser.allMatches(input, start: 3)).deepEquals(['45']);
  });
  test('allMatches(overlapping: true)', () {
    check(parser.allMatches(input, overlapping: true))
        .deepEquals(['12', '23', '45', '56']);
  });
  test('allMatches(start: 3, overlapping: true)', () {
    check(parser.allMatches(input, start: 3, overlapping: true))
        .deepEquals(['45', '56']);
  });
  test('start bounds validation', () {
    check(() => char('a').allMatches('abc', start: -1)).throws<RangeError>();
    check(() => char('a').allMatches('abc', start: 4)).throws<RangeError>();
  });
}
