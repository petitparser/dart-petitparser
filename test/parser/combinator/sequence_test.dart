import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().seq(word()));
  test('operator', () {
    // ignore: petitparser_tools/prefer_typed_sequence
    final parser = char('a') & char('b');
    check(parser).parse('ab').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('x').isFailure.isAtStart;
    check(parser).parse('a').isFailure.position.equals(1);
    check(parser).parse('ax').isFailure.position.equals(1);
  });
  test('converter', () {
    // ignore: petitparser_tools/prefer_typed_sequence
    final parser = [char('a'), char('b')].toSequenceParser();
    check(parser).parse('ab').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('x').isFailure.isAtStart;
    check(parser).parse('a').isFailure.position.equals(1);
    check(parser).parse('ax').isFailure.position.equals(1);
  });
  test('two', () {
    final parser = char('a').seq(char('b'));
    check(parser).parse('ab').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'b']);
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('x').isFailure.isAtStart;
    check(parser).parse('a').isFailure.position.equals(1);
    check(parser).parse('ax').isFailure.position.equals(1);
  });
  test('three', () {
    final parser = char('a').seq(char('b')).seq(char('c'));
    check(parser).parse('abc').isSuccess
      ..isAtEnd
      ..value.deepEquals(['a', 'b', 'c']);
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('x').isFailure.isAtStart;
    check(parser).parse('a').isFailure.position.equals(1);
    check(parser).parse('ax').isFailure.position.equals(1);
    check(parser).parse('ab').isFailure.position.equals(2);
    check(parser).parse('abx').isFailure.position.equals(2);
  });
}
