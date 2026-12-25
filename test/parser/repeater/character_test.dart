import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().starString());
  test('star', () {
    final parser = char('a').starString();
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<SingleCharPredicate>();
    check(parser).parse('').isSuccess
      ..isAtEnd
      ..value.equals('');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
  });
  test('plus', () {
    final parser = char('a').plusString();
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<SingleCharPredicate>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
  });
  test('times', () {
    final parser = char('a').timesString(2);
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<SingleCharPredicate>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..position.equals(2)
      ..value.equals('aa');
    check(char('a').repeat(2, 3).isEqualTo(char('a').repeat(2, 4))).isFalse;
    check(char('a').repeat(1, 3).isEqualTo(char('a').repeat(2, 3))).isFalse;
  });
  test('repeat', () {
    final parser = char('a').repeatString(2, 3);
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<SingleCharPredicate>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isFailure
      ..position.equals(1)
      ..message.equals('"a" expected');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
    check(parser).parse('aaaa').isSuccess
      ..position.equals(3)
      ..value.equals('aaa');
  });
  test('repeat unbounded', () {
    final input = 'a' * 100000;
    final parser = char('a').repeatString(2, unbounded);
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<SingleCharPredicate>();
    check(parser).parse(input).isSuccess
      ..isAtEnd
      ..value.equals(input);
  });
  test('repeat erroneous', () {
    // ignore: petitparser_tools/invalid_repeat_bounds
    check(() => char('a').repeatString(-1, 1))
        .throwsAssertionError(message: 'min must be at least 0, but got -1');
    // ignore: petitparser_tools/invalid_repeat_bounds
    check(() => char('a').repeatString(2, 1))
        .throwsAssertionError(message: 'max must be at least 2, but got 1');
  }, skip: !hasAssertionsEnabled());
  test('any', () {
    final parser = any().plusString();
    check(parser)
        .isA<RepeatingCharacterParser>()
        .has('predicate', (parser) => parser.predicate)
        .isA<ConstantCharPredicate>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
  });
  test('any (unicode)', () {
    final parser = any(unicode: true).plusString();
    check(parser)
        .isA<FlattenParser>()
        .has('delegate', (parser) => parser.delegate)
        .isA<PossessiveRepeatingParser<String>>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('input expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
  });
  test('fallback', () {
    final parser = char('a').settable().plusString();
    check(parser)
        .isA<FlattenParser>()
        .has('delegate', (parser) => parser.delegate)
        .isA<PossessiveRepeatingParser<String>>();
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"a" expected');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('aa').isSuccess
      ..isAtEnd
      ..value.equals('aa');
    check(parser).parse('aaa').isSuccess
      ..isAtEnd
      ..value.equals('aaa');
    check(char('a').plusString().isEqualTo(char('a').starString())).isFalse;
    check(
      char('a')
          .plusString(message: 'a')
          .isEqualTo(char('a').plusString(message: 'b')),
    ).isFalse;
  });
}
