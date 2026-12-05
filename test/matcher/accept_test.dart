import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

void main() {
  test('accept()', () {
    final parser = char('a');
    check(parser.accept('a')).isTrue;
    check(parser.accept('b')).isFalse;
  });
  test('accept (start)', () {
    final parser = char('b');
    check(parser.accept('abc', start: 0)).isFalse;
    check(parser.accept('abc', start: 1)).isTrue;
    check(parser.accept('abc', start: 2)).isFalse;
    check(parser.accept('abc', start: 3)).isFalse;
  });
  test('start bounds validation', () {
    final parser = char('a');
    check(() => parser.accept('abc', start: -1)).throws<RangeError>();
    check(() => parser.accept('abc', start: 4)).throws<RangeError>();
  });
}
