import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(PatternParser('42', 'number expected'));
  test('string', () {
    final parser = PatternParser('42', 'number expected');
    check(parser).parse('42').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('42')
          ..start.equals(0)
          ..end.equals(2),
      );
    check(parser).parse('4').isFailure
      ..isAtStart
      ..message.equals('number expected');
    check(parser).parse('43').isFailure
      ..isAtStart
      ..message.equals('number expected');
  });
  test('regexp', () {
    final parser = PatternParser(RegExp(r'\d+'), 'digits expected');
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('1')
          ..start.equals(0)
          ..end.equals(1),
      );
    check(parser).parse('12').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('12')
          ..start.equals(0)
          ..end.equals(2),
      );
    check(parser).parse('123').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('123')
          ..start.equals(0)
          ..end.equals(3),
      );
    check(parser).parse('1a').isSuccess
      ..position.equals(1)
      ..value.which(
        .it()
          ..match.equals('1')
          ..start.equals(0)
          ..end.equals(1),
      );
    check(parser).parse('').isFailure.isAtStart;
    check(parser).parse('a').isFailure.isAtStart;
    check(parser).parse('a1').isFailure.isAtStart;
  });
  test('regexp groups', () {
    final parser = PatternParser(RegExp(r'(\d+)\s*,\s*(\d+)'), 'pair expected');
    check(parser).parse('1,2').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('1,2')
          ..groups.deepEquals(['1', '2']),
      );
    check(parser).parse('1, 2').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('1, 2')
          ..groups.deepEquals(['1', '2']),
      );
    check(parser).parse('1 ,2').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('1 ,2')
          ..groups.deepEquals(['1', '2']),
      );
    check(parser).parse('1 , 2').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('1 , 2')
          ..groups.deepEquals(['1', '2']),
      );
    check(parser).parse('12,3').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('12,3')
          ..groups.deepEquals(['12', '3']),
      );
    check(parser).parse('12, 3').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('12, 3')
          ..groups.deepEquals(['12', '3']),
      );
    check(parser).parse('12 ,3').isSuccess
      ..isAtEnd
      ..value.which(
        .it()
          ..match.equals('12 ,3')
          ..groups.deepEquals(['12', '3']),
      );
    check(PatternParser('a', 'msg1'))
      ..not(.it()..isDeepEqualTo(PatternParser('a', 'msg2')))
      ..not(.it()..isDeepEqualTo(PatternParser('b', 'msg1')));
  });
}
