import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  checkParserInvariants(any().or(word()));
  test('operator', () {
    // ignore: petitparser_tools/prefer_to_choice_parser
    final parser = char('a') | char('b');
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('c').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
  });
  test('converter', () {
    final parser = [char('a'), char('b')].toChoiceParser();
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('c').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
  });
  test('two', () {
    final parser = char('a').or(char('b'));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('c').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"b" expected');
  });
  test('three', () {
    final parser = char('a').or(char('b')).or(char('c'));
    check(parser).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(parser).parse('b').isSuccess
      ..isAtEnd
      ..value.equals('b');
    check(parser).parse('c').isSuccess
      ..isAtEnd
      ..value.equals('c');
    check(parser).parse('d').isFailure
      ..isAtStart
      ..message.equals('"c" expected');
    check(parser).parse('').isFailure
      ..isAtStart
      ..message.equals('"c" expected');
  });
  test('empty', () {
    check(() => <Parser>[].toChoiceParser()).throwsAssertionError();
  }, skip: !hasAssertionsEnabled());
  group('types', () {
    test('same', () {
      final first = any();
      final second = any();
      check(first).isA<Parser<String>>();
      check(second).isA<Parser<String>>();
      check([first, second].toChoiceParser()).isA<Parser<String>>();
      // TODO(renggli): https://github.com/dart-lang/language/issues/1557
      // check(first | second).isA<Parser<String>>();
      // check(first.or(second)).isA<Parser<String>>();
    });
    test('different', () {
      final first = any().map(int.parse);
      final second = any().map(double.parse);
      check(first).isA<Parser<int>>();
      check(second).isA<Parser<double>>();
      check([first, second].toChoiceParser()).isA<Parser<num>>();
      // TODO(renggli): https://github.com/dart-lang/language/issues/1557
      // check(first | second).isA<Parser<num>>();
      // check(first.or(second)).isA<Parser<num>>();
    });
  });
  group('failure joining', () {
    const failureA0 = Failure('A0', 0, 'A0');
    const failureA1 = Failure('A1', 1, 'A1');
    const failureB0 = Failure('B0', 0, 'B0');
    const failureB1 = Failure('B1', 1, 'B1');
    final parsers = [
      seq2(anyOf('ab').plus(), anyOf('12').plus()),
      seq2(anyOf('ac').plus(), anyOf('13').plus()),
      seq2(anyOf('ad').plus(), anyOf('14').plus()),
    ].map((parser) => parser.flatten());
    test('construction', () {
      final defaultTwo = any().or(any());
      check(defaultTwo.failureJoiner(failureA1, failureA0)).equals(failureA0);
      final customTwo = any().or(any(), failureJoiner: selectFarthest);
      check(customTwo.failureJoiner(failureA1, failureA0)).equals(failureA1);
      final customCopy = customTwo.copy();
      check(customCopy.failureJoiner(failureA1, failureA0)).equals(failureA1);
      final customThree = any()
          .or(any(), failureJoiner: selectFarthest)
          .or(any());
      check(customThree.failureJoiner(failureA1, failureA0)).equals(failureA1);
    });
    test('select first', () {
      final parser = parsers.toChoiceParser(failureJoiner: selectFirst);
      check(selectFirst(failureA0, failureB0)).equals(failureA0);
      check(selectFirst(failureB0, failureA0)).equals(failureB0);
      check(parser).parse('ab12').isSuccess
        ..isAtEnd
        ..value.equals('ab12');
      check(parser).parse('ac13').isSuccess
        ..isAtEnd
        ..value.equals('ac13');
      check(parser).parse('ad14').isSuccess
        ..isAtEnd
        ..value.equals('ad14');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('any of "ab" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('any of "12" expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('any of "12" expected');
      check(parser).parse('ac').isFailure
        ..position.equals(1)
        ..message.equals('any of "12" expected');
      check(parser).parse('ad').isFailure
        ..position.equals(1)
        ..message.equals('any of "12" expected');
    });
    test('select last', () {
      final parser = parsers.toChoiceParser(failureJoiner: selectLast);
      check(selectLast(failureA0, failureB0)).equals(failureB0);
      check(selectLast(failureB0, failureA0)).equals(failureA0);
      check(parser).parse('ab12').isSuccess
        ..isAtEnd
        ..value.equals('ab12');
      check(parser).parse('ac13').isSuccess
        ..isAtEnd
        ..value.equals('ac13');
      check(parser).parse('ad14').isSuccess
        ..isAtEnd
        ..value.equals('ad14');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('any of "ad" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('any of "14" expected');
      check(parser).parse('ab').isFailure
        ..position.equals(1)
        ..message.equals('any of "14" expected');
      check(parser).parse('ac').isFailure
        ..position.equals(1)
        ..message.equals('any of "14" expected');
      check(parser).parse('ad').isFailure
        ..position.equals(2)
        ..message.equals('any of "14" expected');
    });
    test('farthest failure', () {
      final parser = parsers.toChoiceParser(failureJoiner: selectFarthest);
      check(selectFarthest(failureA0, failureB0)).equals(failureB0);
      check(selectFarthest(failureA0, failureB1)).equals(failureB1);
      check(selectFarthest(failureB0, failureA0)).equals(failureA0);
      check(selectFarthest(failureB1, failureA0)).equals(failureB1);
      check(parser).parse('ab12').isSuccess
        ..isAtEnd
        ..value.equals('ab12');
      check(parser).parse('ac13').isSuccess
        ..isAtEnd
        ..value.equals('ac13');
      check(parser).parse('ad14').isSuccess
        ..isAtEnd
        ..value.equals('ad14');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('any of "ad" expected');
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals('any of "14" expected');
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('any of "12" expected');
      check(parser).parse('ac').isFailure
        ..position.equals(2)
        ..message.equals('any of "13" expected');
      check(parser).parse('ad').isFailure
        ..position.equals(2)
        ..message.equals('any of "14" expected');
    });
    test('farthest failure and joined', () {
      final parser = parsers.toChoiceParser(
        failureJoiner: selectFarthestJoined,
      );
      check(selectFarthestJoined(failureA0, failureB1)).equals(failureB1);
      check(selectFarthestJoined(failureB1, failureA0)).equals(failureB1);
      check(selectFarthestJoined(failureA0, failureB0).message)
          .equals('A0 OR B0');
      check(selectFarthestJoined(failureB0, failureA0).message)
          .equals('B0 OR A0');
      check(selectFarthestJoined(failureA1, failureB1).message)
          .equals('A1 OR B1');
      check(selectFarthestJoined(failureB1, failureA1).message)
          .equals('B1 OR A1');
      check(parser).parse('ab12').isSuccess
        ..isAtEnd
        ..value.equals('ab12');
      check(parser).parse('ac13').isSuccess
        ..isAtEnd
        ..value.equals('ac13');
      check(parser).parse('ad14').isSuccess
        ..isAtEnd
        ..value.equals('ad14');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals(
          'any of "ab" expected OR '
          'any of "ac" expected OR any of "ad" expected',
        );
      check(parser).parse('a').isFailure
        ..position.equals(1)
        ..message.equals(
          'any of "12" expected OR '
          'any of "13" expected OR any of "14" expected',
        );
      check(parser).parse('ab').isFailure
        ..position.equals(2)
        ..message.equals('any of "12" expected');
      check(parser).parse('ac').isFailure
        ..position.equals(2)
        ..message.equals('any of "13" expected');
      check(parser).parse('ad').isFailure
        ..position.equals(2)
        ..message.equals('any of "14" expected');
    });
    test('equality checks failureJoiner', () {
      final a = [char('1'), char('2')].toChoiceParser();
      final b = [
        char('1'),
        char('2'),
      ].toChoiceParser(failureJoiner: selectFarthest);
      check(a.isEqualTo(b)).isFalse;
    });
  });
}
