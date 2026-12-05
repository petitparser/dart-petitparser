import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:test/scaffolding.dart';

import 'utils/assertions.dart';
import 'utils/checks.dart';

void main() {
  group('greedy', () {
    checkParserInvariants(any().starGreedy(digit()));
    test('star', () {
      final parser = word().starGreedy(digit());
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('ab').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isSuccess
        ..isAtStart
        ..value.isEmpty;
      check(parser).parse('a1').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('12').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['1']);
      check(parser).parse('a12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', '1']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', '1']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', '1']);
      check(parser).parse('123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['1', '2']);
      check(parser).parse('a123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', '1', '2']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', '1', '2']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(5)
        ..value.deepEquals(['a', 'b', 'c', '1', '2']);
    });
    test('plus', () {
      final parser = word().plusGreedy(digit());
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('letter or digit expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('ab').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('a1').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('12').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['1']);
      check(parser).parse('a12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', '1']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', '1']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', '1']);
      check(parser).parse('123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['1', '2']);
      check(parser).parse('a123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', '1', '2']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', '1', '2']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(5)
        ..value.deepEquals(['a', 'b', 'c', '1', '2']);
    });
    test('repeat', () {
      final parser = word().repeatGreedy(digit(), 2, 4);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('letter or digit expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('letter or digit expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('abc').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('abcd').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('abcde').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter or digit expected');
      check(parser).parse('a1').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('abcd1').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde1').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('12').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('a12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', '1']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', '1']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', '1']);
      check(parser).parse('abcd12').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde12').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['1', '2']);
      check(parser).parse('a123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', '1', '2']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', '1', '2']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', '1']);
      check(parser).parse('abcd123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde123').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
    });
    test('repeat unbounded', () {
      final inputLetter = List.filled(100000, 'a');
      final inputDigit = List.filled(100000, '1');
      final parser = word().repeatGreedy(digit(), 2, unbounded);
      check(parser).parse('${inputLetter.join()}1').isSuccess
        ..position.equals(inputLetter.length)
        ..value.deepEquals(inputLetter);
      check(parser).parse('${inputDigit.join()}1').isSuccess
        ..position.equals(inputDigit.length)
        ..value.deepEquals(inputDigit);
    });
    test('infinite loop', () {
      final inner = epsilon(), limiter = failure<void>();
      check(() => inner.starGreedy(limiter).parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.starGreedy(limiter).fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plusGreedy(limiter).parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plusGreedy(limiter).fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
    }, skip: !hasAssertionsEnabled());
  });
  group('lazy', () {
    checkParserInvariants(any().starLazy(digit()));
    test('star', () {
      final parser = word().starLazy(digit());
      check(parser).parse('').isFailure.isAtStart;
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('1').isSuccess
        ..isAtStart
        ..value.isEmpty;
      check(parser).parse('a1').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('12').isSuccess
        ..isAtStart
        ..value.isEmpty;
      check(parser).parse('a12').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('123').isSuccess
        ..isAtStart
        ..value.isEmpty;
      check(parser).parse('a123').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
    });
    test('plus', () {
      final parser = word().plusLazy(digit());
      check(parser).parse('').isFailure.isAtStart;
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
      check(parser).parse('a1').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('12').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['1']);
      check(parser).parse('a12').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('123').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['1']);
      check(parser).parse('a123').isSuccess
        ..position.equals(1)
        ..value.deepEquals(['a']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
    });
    test('repeat', () {
      final parser = word().repeatLazy(digit(), 2, 4);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('letter or digit expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('letter or digit expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('abc').isFailure
        ..position.equals(3)
        ..message.equals('digit expected');
      check(parser).parse('abcd').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
      check(parser).parse('abcde').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter or digit expected');
      check(parser).parse('a1').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('ab1').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc1').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('abcd1').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde1').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
      check(parser).parse('12').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('a12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', '1']);
      check(parser).parse('ab12').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc12').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('abcd12').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde12').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
      check(parser).parse('123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['1', '2']);
      check(parser).parse('a123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', '1']);
      check(parser).parse('ab123').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'b']);
      check(parser).parse('abc123').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'b', 'c']);
      check(parser).parse('abcd123').isSuccess
        ..position.equals(4)
        ..value.deepEquals(['a', 'b', 'c', 'd']);
      check(parser).parse('abcde123').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
    });
    test('repeat unbounded', () {
      final input = List.filled(100000, 'a');
      final parser = word().repeatLazy(digit(), 2, unbounded);
      check(parser).parse('${input.join()}1111').isSuccess
        ..position.equals(input.length)
        ..value.deepEquals(input);
    });
    test('infinite loop', () {
      final inner = epsilon(), limiter = failure<void>();
      check(() => inner.starLazy(limiter).parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.starLazy(limiter).fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plusLazy(limiter).parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plusLazy(limiter).fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
    }, skip: !hasAssertionsEnabled());
  });
  group('possessive', () {
    checkParserInvariants(any().star());
    test('star', () {
      final parser = char('a').star();
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.isEmpty;
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a']);
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('aaa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a', 'a']);
    });
    test('plus', () {
      final parser = char('a').plus();
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a']);
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('aaa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a', 'a']);
    });
    test('times', () {
      final parser = char('a').times(2);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('aaa').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'a']);
    });
    test('repeat', () {
      final parser = char('a').repeat(2, 3);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('aaa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a', 'a']);
      check(parser).parse('aaaa').isSuccess
        ..position.equals(3)
        ..value.deepEquals(['a', 'a', 'a']);
    });
    test('repeat unbounded', () {
      final input = List.filled(100000, 'a');
      final parser = char('a').repeat(2, unbounded);
      check(parser).parse(input.join()).isSuccess
        ..isAtEnd
        ..value.deepEquals(input);
    });
    test('repeat erroneous', () {
      check(() => char('a').repeat(-1, 1))
          .throwsAssertionError(message: 'min must be at least 0, but got -1');
      check(() => char('a').repeat(2, 1))
          .throwsAssertionError(message: 'max must be at least 2, but got 1');
    }, skip: !hasAssertionsEnabled());
    test('times', () {
      final parser = char('a').times(2);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('aa').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('aaa').isSuccess
        ..position.equals(2)
        ..value.deepEquals(['a', 'a']);
    });
    test('infinite loop', () {
      final inner = epsilon();
      check(() => inner.star().parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.star().fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plus().parse(''))
          .throwsAssertionError(message: '$inner must always consume');
      check(() => inner.plus().fastParseOn('', 0))
          .throwsAssertionError(message: '$inner must always consume');
    }, skip: !hasAssertionsEnabled());
  });
  group('string', () {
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
      check(() => char('a').repeatString(-1, 1))
          .throwsAssertionError(message: 'min must be at least 0, but got -1');
      check(() => char('a').repeatString(2, 1))
          .throwsAssertionError(message: 'max must be at least 2, but got 1');
    }, skip: !hasAssertionsEnabled());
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
  });
  group('separated', () {
    checkParserInvariants(digit().starSeparated(letter()));
    test('star', () {
      final parser = digit().starSeparated(letter());
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.isEmpty
            ..separators.isEmpty,
        );
      check(parser).parse('a').isSuccess
        ..isAtStart
        ..value.which(
          .it()
            ..elements.isEmpty
            ..separators.isEmpty,
        );
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1'])
            ..separators.isEmpty,
        );
      check(parser).parse('1a').isSuccess
        ..position.equals(1)
        ..value.which(
          .it()
            ..elements.deepEquals(['1'])
            ..separators.isEmpty,
        );
      check(parser).parse('1a2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b').isSuccess
        ..position.equals(3)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3', '4'])
            ..separators.deepEquals(['a', 'b', 'c']),
        );
      check(parser).parse('1a2b3c4d').isSuccess
        ..position.equals(7)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3', '4'])
            ..separators.deepEquals(['a', 'b', 'c']),
        );
    });
    test('nullable element with consuming separator', () {
      final parser = epsilon().starSeparated(char(','));
      check(parser).parse(',,').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals([null, null, null])
            ..separators.deepEquals([',', ',']),
        );
    });
    test('consuming element with nullable separator', () {
      final parser = any().starSeparated(epsilon());
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['a', 'b'])
            ..separators.deepEquals([null]),
        );
    });
    test('infinite loop', () {
      final parser = epsilon().starSeparated(epsilon());
      check(() => parser.parse('')).throwsAssertionError(
        message: 'EpsilonParser<void>[null] and EpsilonParser<void>[null] must consume',
      );
      check(() => parser.fastParseOn('', 0)).throwsAssertionError(
        message: 'EpsilonParser<void>[null] and EpsilonParser<void>[null] must consume',
      );
    }, skip: !hasAssertionsEnabled());
    test('inconsistent elements and separators assertion', () {
      check(() => SeparatedList(['a', 'b'], const [])).throwsAssertionError(
        message: 'Inconsistent number of elements ([a, b]) and separators ([])',
      );
    }, skip: !hasAssertionsEnabled());
    test('plus', () {
      final parser = digit().plusSeparated(letter());
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1'])
            ..separators.isEmpty,
        );
      check(parser).parse('1a').isSuccess
        ..position.equals(1)
        ..value.which(
          .it()
            ..elements.deepEquals(['1'])
            ..separators.isEmpty,
        );
      check(parser).parse('1a2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b').isSuccess
        ..position.equals(3)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3', '4'])
            ..separators.deepEquals(['a', 'b', 'c']),
        );
      check(parser).parse('1a2b3c4d').isSuccess
        ..position.equals(7)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3', '4'])
            ..separators.deepEquals(['a', 'b', 'c']),
        );
    });
    test('nullable element with consuming separator', () {
      final parser = epsilon().starSeparated(char(','));
      check(parser).parse(',,').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals([null, null, null])
            ..separators.deepEquals([',', ',']),
        );
    });
    test('consuming element with nullable separator', () {
      final parser = any().starSeparated(epsilon());
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['a', 'b'])
            ..separators.deepEquals([null]),
        );
    });
    test('infinite loop', () {
      final parser = epsilon().starSeparated(epsilon());
      check(() => parser.parse('')).throwsAssertionError(
        message: 'EpsilonParser<void>[null] and EpsilonParser<void>[null] must consume',
      );
      check(() => parser.fastParseOn('', 0)).throwsAssertionError(
        message: 'EpsilonParser<void>[null] and EpsilonParser<void>[null] must consume',
      );
    }, skip: !hasAssertionsEnabled());
    test('times', () {
      final parser = digit().timesSeparated(letter(), 3);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('1a').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('1a2').isFailure
        ..position.equals(3)
        ..message.equals('letter expected');
      check(parser).parse('1a2b').isFailure
        ..position.equals(4)
        ..message.equals('digit expected');
      check(parser).parse('1a2b3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4d').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
    });
    test('repeat', () {
      final parser = digit().repeatSeparated(letter(), 2, 3);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('1a').isFailure
        ..position.equals(2)
        ..message.equals('digit expected');
      check(parser).parse('1a2').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b').isSuccess
        ..position.equals(3)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2'])
            ..separators.deepEquals(['a']),
        );
      check(parser).parse('1a2b3').isSuccess
        ..isAtEnd
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
      check(parser).parse('1a2b3c4d').isSuccess
        ..position.equals(5)
        ..value.which(
          .it()
            ..elements.deepEquals(['1', '2', '3'])
            ..separators.deepEquals(['a', 'b']),
        );
    });
    group('separated list', () {
      final empty = SeparatedList<String, String>([], []);
      final single = SeparatedList<String, String>(['1'], []);
      final double = SeparatedList<String, String>(['1', '2'], ['+']);
      final triple = SeparatedList<String, String>(['1', '2', '3'], ['+', '-']);
      final quadruple = SeparatedList<String, String>(
        ['1', '2', '3', '4'],
        ['+', '-', '*'],
      );
      final mixed = SeparatedList<int, String>([1, 2, 3], ['+', '-']);
      String combinator(String first, String separator, String second) =>
          '($first$separator$second)';
      test('elements', () {
        check(empty.elements).isEmpty;
        check(single.elements).deepEquals(['1']);
        check(double.elements).deepEquals(['1', '2']);
        check(triple.elements).deepEquals(['1', '2', '3']);
        check(quadruple.elements).deepEquals(['1', '2', '3', '4']);
        check(mixed.elements).deepEquals([1, 2, 3]);
      });
      test('separators', () {
        check(empty.separators).isEmpty;
        check(single.separators).isEmpty;
        check(double.separators).deepEquals(['+']);
        check(triple.separators).deepEquals(['+', '-']);
        check(quadruple.separators).deepEquals(['+', '-', '*']);
        check(mixed.separators).deepEquals(['+', '-']);
      });
      test('sequence', () {
        check(empty.sequential).isEmpty;
        check(single.sequential).deepEquals(['1']);
        check(double.sequential).deepEquals(['1', '+', '2']);
        check(triple.sequential).deepEquals(['1', '+', '2', '-', '3']);
        check(quadruple.sequential)
            .deepEquals(['1', '+', '2', '-', '3', '*', '4']);
        check(mixed.sequential).deepEquals([1, '+', 2, '-', 3]);
      });
      test('foldLeft', () {
        check(() => empty.foldLeft(combinator)).throws<StateError>();
        check(single.foldLeft(combinator)).equals('1');
        check(double.foldLeft(combinator)).equals('(1+2)');
        check(triple.foldLeft(combinator)).equals('((1+2)-3)');
        check(quadruple.foldLeft(combinator)).equals('(((1+2)-3)*4)');
      });
      test('foldRight', () {
        check(() => empty.foldRight(combinator)).throws<StateError>();
        check(single.foldRight(combinator)).equals('1');
        check(double.foldRight(combinator)).equals('(1+2)');
        check(triple.foldRight(combinator)).equals('(1+(2-3))');
        check(quadruple.foldRight(combinator)).equals('(1+(2-(3*4)))');
      });
      test('toString', () {
        check(empty.toString())
            .isCustomToString(rest: ['SeparatedList', '<String, String>()']);
        check(single.toString())
            .isCustomToString(rest: ['SeparatedList', '<String, String>(1)']);
        check(double.toString())
            .isCustomToString(rest: ['SeparatedList', '(1, +, 2)']);
        check(triple.toString())
            .isCustomToString(rest: ['SeparatedList', '(1, +, 2, -, 3)']);
        check(quadruple.toString())
            .isCustomToString(rest: ['SeparatedList', '(1, +, 2, -, 3, *, 4)']);
        check(mixed.toString())
            .isCustomToString(rest: ['SeparatedList', '(1, +, 2, -, 3)']);
      });
    });
  });
  group('empty list isolation and min failures', () {
    test('star repeaters return fresh growable lists on zero matches', () {
      final possessive = char('a').star();
      final p1 = possessive.parse('').value;
      p1.add('x');
      check(possessive.parse('').value).isEmpty;

      final separated = char('a').starSeparated(char(','));
      final s1 = separated.parse('').value;
      s1.elements.add('x');
      s1.separators.add(',');
      final s2 = separated.parse('').value;
      check(s2.elements).isEmpty;
      check(s2.separators).isEmpty;

      final lazy = char('a').starLazy(digit());
      final l1 = lazy.parse('1').value;
      l1.add('x');
      check(lazy.parse('1').value).isEmpty;

      final greedy = char('a').starGreedy(digit());
      final g1 = greedy.parse('1').value;
      g1.add('x');
      check(greedy.parse('1').value).isEmpty;
    });
    test('repeaters with min > 0 fail cleanly at 0 and 1 matches', () {
      check(char('a').plus()).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').times(2)).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').times(2)).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');

      check(char('a').plusSeparated(char(','))).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').timesSeparated(char(','), 2)).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').timesSeparated(char(','), 2)).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('"," expected');
      check(char('a').timesSeparated(char(','), 2)).parse('a,').isFailure
        ..position.equals(2)
        ..message.equals('"a" expected');

      check(char('a').plusLazy(digit())).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').repeatLazy(digit(), 2, 3)).parse('a1').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');

      check(char('a').plusGreedy(digit())).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(char('a').repeatGreedy(digit(), 2, 3)).parse('a1').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
    });
  });
}
