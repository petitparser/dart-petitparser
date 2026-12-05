import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

void main() {
  test('single', () {
    final parser1 = lowercase();
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1]);
  });
  test('nested', () {
    final parser3 = lowercase();
    final parser2 = parser3.star();
    final parser1 = parser2.flatten();
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1, parser2, parser3]);
  });
  test('branched', () {
    final parser3 = lowercase();
    final parser2 = uppercase();
    final parser1 = parser2.seq(parser3);
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1, parser2, parser3]);
  });
  test('duplicated', () {
    final parser2 = uppercase();
    final parser1 = parser2.seq(parser2);
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1, parser2]);
  });
  test('knot', () {
    final parser1 = undefined<void>();
    parser1.set(parser1);
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1]);
  });
  test('looping', () {
    final parser1 = undefined<void>();
    final parser2 = undefined<void>();
    final parser3 = undefined<void>();
    parser1.set(parser2);
    parser2.set(parser3);
    parser3.set(parser1);
    final parsers = allParser(parser1).toList();
    check(parsers).deepEquals([parser1, parser2, parser3]);
  });
}
