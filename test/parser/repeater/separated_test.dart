import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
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
  test('empty list isolation on zero matches', () {
    final separated = char('a').starSeparated(char(','));
    final s1 = separated.parse('').value;
    s1.elements.add('x');
    s1.separators.add(',');
    final s2 = separated.parse('').value;
    check(s2.elements).isEmpty;
    check(s2.separators).isEmpty;
  });
  test('min > 0 failures', () {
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
}
