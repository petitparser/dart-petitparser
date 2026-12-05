import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

void main() {
  const input = 'a123b45';
  final pattern = digit().seq(digit()).toPattern();
  test('allMatches()', () {
    final matches = pattern.allMatches(input);
    check(matches.map((matcher) => matcher.pattern))
        .deepEquals([pattern, pattern]);
    check(matches.map((matcher) => matcher.input)).deepEquals([input, input]);
    check(matches.map((matcher) => matcher.start)).deepEquals([1, 5]);
    check(matches.map((matcher) => matcher.end)).deepEquals([3, 7]);
    check(matches.map((matcher) => matcher.groupCount)).deepEquals([0, 0]);
    check(matches.map((matcher) => matcher[0])).deepEquals(['12', '45']);
    check(matches.map((matcher) => matcher.group(0))).deepEquals(['12', '45']);
    check(matches.map((matcher) => matcher.groups([0, 1]))).deepEquals([
      ['12', null],
      ['45', null],
    ]);
  });
  test('allMatches() (empty match)', () {
    final pattern = digit().star().toPattern();
    final matches = pattern.allMatches(input);
    check(matches.map((matcher) => matcher[0]))
        .deepEquals(['', '123', '', '45', '']);
  });
  test('matchAsPrefix()', () {
    final match1 = pattern.matchAsPrefix(input);
    check(match1).isNull;
    final match2 = pattern.matchAsPrefix(input, 2);
    check(match2).isNotNull()
      ..has('pattern', (m) => m.pattern).equals(pattern)
      ..has('input', (m) => m.input).equals(input)
      ..start.equals(2)
      ..end.equals(4)
      ..has('groupCount', (m) => m.groupCount).equals(0)
      ..has('[0]', (m) => m[0]).equals('23')
      ..match.equals('23')
      ..has('groups([0, 1])', (m) => m.groups([0, 1])).deepEquals(['23', null]);
  });
  test('startsWith()', () {
    check(input.startsWith(pattern)).isFalse;
    check(input.startsWith(pattern, 1)).isTrue;
    check(input.startsWith(pattern, 2)).isTrue;
    check(input.startsWith(pattern, 3)).isFalse;
  });
  test('indexOf()', () {
    check(input.indexOf(pattern)).equals(1);
    check(input.indexOf(pattern)).equals(1);
    check(input.indexOf(pattern, 1)).equals(1);
    check(input.indexOf(pattern, 2)).equals(2);
    check(input.indexOf(pattern, 3)).equals(5);
  });
  test('lastIndexOf()', () {
    check(input.lastIndexOf(pattern)).equals(5);
    check(input.lastIndexOf(pattern, 0)).equals(-1);
    check(input.lastIndexOf(pattern, 1)).equals(1);
    check(input.lastIndexOf(pattern, 2)).equals(2);
    check(input.lastIndexOf(pattern, 3)).equals(2);
  });
  test('contains()', () {
    check(input.contains(pattern)).isTrue;
  });
  test('replaceFirst()', () {
    check(input.replaceFirst(pattern, '!')).equals('a!3b45');
  });
  test('replaceFirstMapped()', () {
    check(input.replaceFirstMapped(pattern, (match) => '!${match[0]}!'))
        .equals('a!12!3b45');
  });
  test('replaceAll()', () {
    check(input.replaceAll(pattern, '!')).equals('a!3b!');
  });
  test('replaceAllMapped()', () {
    check(input.replaceAllMapped(pattern, (match) => '!${match[0]}!'))
        .equals('a!12!3b!45!');
  });
  test('split()', () {
    check(input.split(pattern)).deepEquals(['a', '3b', '']);
  });
  test('splitMapJoin()', () {
    check(
      input.splitMapJoin(
        pattern,
        onMatch: (match) => '!${match[0]}!',
        onNonMatch: (nonMatch) => '?$nonMatch?',
      ),
    ).equals('?a?!12!?3b?!45!??');
  });
  test('start bounds validation', () {
    final pattern = char('a').toPattern();
    check(() => pattern.allMatches('abc', -1)).throws<RangeError>();
    check(() => pattern.allMatches('abc', 4)).throws<RangeError>();
    check(() => pattern.matchAsPrefix('abc', -1)).throws<RangeError>();
    check(() => pattern.matchAsPrefix('abc', 4)).throws<RangeError>();
  });
}
