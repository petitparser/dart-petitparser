import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().flatten());
  test('default', () {
    // ignore: petitparser_tools/character_repeater
    final parser = digit().repeat(2, unbounded).flatten();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(parser).parse('1').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(parser).parse('1a').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(parser).parse('12').isSuccess
      ..isAtEnd
      ..value.equals('12');
    check(parser).parse('123').isSuccess
      ..isAtEnd
      ..value.equals('123');
    check(parser).parse('1234').isSuccess
      ..isAtEnd
      ..value.equals('1234');
  });
  test('with message', () {
    final parser = digit()
        .repeat(2, unbounded)
        .flatten(message: 'gimme a number');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('gimme a number');
    check(parser).parse('a').isFailure
      ..isAtStart
      ..message.equals('gimme a number');
    check(parser).parse('1').isFailure
      ..isAtStart
      ..message.equals('gimme a number');
    check(parser).parse('1a').isFailure
      ..isAtStart
      ..message.equals('gimme a number');
    check(parser).parse('12').isSuccess
      ..isAtEnd
      ..value.equals('12');
    check(parser).parse('123').isSuccess
      ..isAtEnd
      ..value.equals('123');
    check(parser).parse('1234').isSuccess
      ..isAtEnd
      ..value.equals('1234');
  });
  test('nested', () {
    // ignore: petitparser_tools/character_repeater
    final parser = digit().star().flatten().plusSeparated(char(',')).flatten();
    check(parser).parse('1').isSuccess
      ..isAtEnd
      ..value.equals('1');
    check(parser).parse('1,12').isSuccess
      ..isAtEnd
      ..value.equals('1,12');
    check(parser).parse('1,12,123').isSuccess
      ..isAtEnd
      ..value.equals('1,12,123');
  });
  test('equality', () {
    check(digit().flatten().isEqualTo(digit().flatten(message: 'num'))).isFalse;
    check(
      digit().flatten(message: 'a').isEqualTo(digit().flatten(message: 'a')),
    ).isTrue;
  });
}
