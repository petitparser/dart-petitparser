import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import 'generated/sequence_test.dart' as sequence_test;
import 'utils/assertions.dart';
import 'utils/checks.dart';

void main() {
  group('and', () {
    expectParserInvariants(any().and());
    test('default', () {
      final parser = char('a').and();
      check(parser).parseSuccess('a', result: 'a', position: 0);
      check(parser).parseFailure('b', message: '"a" expected');
      check(parser).parseFailure('', message: '"a" expected');
    });
  });
  group('choice', () {
    expectParserInvariants(any().or(word()));
    test('operator', () {
      final parser = char('a') | char('b');
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: 'b');
      check(parser).parseFailure('c', message: '"b" expected');
      check(parser).parseFailure('', message: '"b" expected');
    });
    test('converter', () {
      final parser = [char('a'), char('b')].toChoiceParser();
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: 'b');
      check(parser).parseFailure('c', message: '"b" expected');
      check(parser).parseFailure('', message: '"b" expected');
    });
    test('two', () {
      final parser = char('a').or(char('b'));
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: 'b');
      check(parser).parseFailure('c', message: '"b" expected');
      check(parser).parseFailure('', message: '"b" expected');
    });
    test('three', () {
      final parser = char('a').or(char('b')).or(char('c'));
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: 'b');
      check(parser).parseSuccess('c', result: 'c');
      check(parser).parseFailure('d', message: '"c" expected');
      check(parser).parseFailure('', message: '"c" expected');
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
        anyOf('ab').plus() & anyOf('12').plus(),
        anyOf('ac').plus() & anyOf('13').plus(),
        anyOf('ad').plus() & anyOf('14').plus(),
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
        check(customThree.failureJoiner(failureA1, failureA0))
            .equals(failureA1);
      });
      test('select first', () {
        final parser = parsers.toChoiceParser(failureJoiner: selectFirst);
        check(selectFirst(failureA0, failureB0)).equals(failureA0);
        check(selectFirst(failureB0, failureA0)).equals(failureB0);
        check(parser).parseSuccess('ab12', result: 'ab12');
        check(parser).parseSuccess('ac13', result: 'ac13');
        check(parser).parseSuccess('ad14', result: 'ad14');
        check(parser).parseFailure('', message: 'any of "ab" expected');
        check(parser)
            .parseFailure('a', position: 1, message: 'any of "12" expected');
        check(parser)
            .parseFailure('ab', position: 2, message: 'any of "12" expected');
        check(parser)
            .parseFailure('ac', position: 1, message: 'any of "12" expected');
        check(parser)
            .parseFailure('ad', position: 1, message: 'any of "12" expected');
      });
      test('select last', () {
        final parser = parsers.toChoiceParser(failureJoiner: selectLast);
        check(selectLast(failureA0, failureB0)).equals(failureB0);
        check(selectLast(failureB0, failureA0)).equals(failureA0);
        check(parser).parseSuccess('ab12', result: 'ab12');
        check(parser).parseSuccess('ac13', result: 'ac13');
        check(parser).parseSuccess('ad14', result: 'ad14');
        check(parser).parseFailure('', message: 'any of "ad" expected');
        check(parser)
            .parseFailure('a', position: 1, message: 'any of "14" expected');
        check(parser)
            .parseFailure('ab', position: 1, message: 'any of "14" expected');
        check(parser)
            .parseFailure('ac', position: 1, message: 'any of "14" expected');
        check(parser)
            .parseFailure('ad', position: 2, message: 'any of "14" expected');
      });
      test('farthest failure', () {
        final parser = parsers.toChoiceParser(failureJoiner: selectFarthest);
        check(selectFarthest(failureA0, failureB0)).equals(failureB0);
        check(selectFarthest(failureA0, failureB1)).equals(failureB1);
        check(selectFarthest(failureB0, failureA0)).equals(failureA0);
        check(selectFarthest(failureB1, failureA0)).equals(failureB1);
        check(parser).parseSuccess('ab12', result: 'ab12');
        check(parser).parseSuccess('ac13', result: 'ac13');
        check(parser).parseSuccess('ad14', result: 'ad14');
        check(parser).parseFailure('', message: 'any of "ad" expected');
        check(parser)
            .parseFailure('a', position: 1, message: 'any of "14" expected');
        check(parser)
            .parseFailure('ab', position: 2, message: 'any of "12" expected');
        check(parser)
            .parseFailure('ac', position: 2, message: 'any of "13" expected');
        check(parser)
            .parseFailure('ad', position: 2, message: 'any of "14" expected');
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
        check(parser).parseSuccess('ab12', result: 'ab12');
        check(parser).parseSuccess('ac13', result: 'ac13');
        check(parser).parseSuccess('ad14', result: 'ad14');
        check(parser).parseFailure(
          '',
          message:
              'any of "ab" expected OR '
              'any of "ac" expected OR any of "ad" expected',
        );
        check(parser).parseFailure(
          'a',
          position: 1,
          message:
              'any of "12" expected OR '
              'any of "13" expected OR any of "14" expected',
        );
        check(parser)
            .parseFailure('ab', position: 2, message: 'any of "12" expected');
        check(parser)
            .parseFailure('ac', position: 2, message: 'any of "13" expected');
        check(parser)
            .parseFailure('ad', position: 2, message: 'any of "14" expected');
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
  });
  group('not', () {
    expectParserInvariants(any().not());
    test('default', () {
      final parser = char('a').not(message: 'not "a" expected');
      check(parser).parseFailure('a', message: 'not "a" expected');
      check(parser).parseSuccess(
        'b',
        result: (Subject<dynamic> it) =>
            it.isA<Failure>().isFailure(position: 0, message: '"a" expected'),
        position: 0,
      );
      check(parser).parseSuccess(
        '',
        result: (Subject<dynamic> it) =>
            it.isA<Failure>().isFailure(position: 0, message: '"a" expected'),
        position: 0,
      );
    });
    test('neg', () {
      final parser = digit().neg(message: 'no digit expected');
      check(parser).parseFailure('1', message: 'no digit expected');
      check(parser).parseFailure('9', message: 'no digit expected');
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess(' ', result: ' ');
      check(parser).parseFailure('', message: 'input expected');
      check(digit().not(message: 'a').isEqualTo(digit().not(message: 'b')))
          .isFalse;
    });
  });
  group('optional', () {
    expectParserInvariants(any().optional());
    test('without default', () {
      final parser = char('a').optional();
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: null, position: 0);
      check(parser).parseSuccess('', result: null);
    });
    test('with default', () {
      final parser = char('a').optionalWith('0');
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('b', result: '0', position: 0);
      check(parser).parseSuccess('', result: '0');
      check(char('a').optionalWith('0').isEqualTo(char('a').optionalWith('1')))
          .isFalse;
    });
  });
  group('sequence', () {
    expectParserInvariants(any().seq(word()));
    test('operator', () {
      final parser = char('a') & char('b');
      check(parser).parseSuccess('ab', result: ['a', 'b']);
      check(parser).parseFailure('');
      check(parser).parseFailure('x');
      check(parser).parseFailure('a', position: 1);
      check(parser).parseFailure('ax', position: 1);
    });
    test('converter', () {
      final parser = [char('a'), char('b')].toSequenceParser();
      check(parser).parseSuccess('ab', result: ['a', 'b']);
      check(parser).parseFailure('');
      check(parser).parseFailure('x');
      check(parser).parseFailure('a', position: 1);
      check(parser).parseFailure('ax', position: 1);
    });
    test('two', () {
      final parser = char('a').seq(char('b'));
      check(parser).parseSuccess('ab', result: ['a', 'b']);
      check(parser).parseFailure('');
      check(parser).parseFailure('x');
      check(parser).parseFailure('a', position: 1);
      check(parser).parseFailure('ax', position: 1);
    });
    test('three', () {
      final parser = char('a').seq(char('b')).seq(char('c'));
      check(parser).parseSuccess('abc', result: ['a', 'b', 'c']);
      check(parser).parseFailure('');
      check(parser).parseFailure('x');
      check(parser).parseFailure('a', position: 1);
      check(parser).parseFailure('ax', position: 1);
      check(parser).parseFailure('ab', position: 2);
      check(parser).parseFailure('abx', position: 2);
    });
  });
  group('sequence (typed)', sequence_test.main);
  group('settable', () {
    expectParserInvariants(any().settable());
    test('default', () {
      final inner = char('a');
      final parser = inner.settable();
      check(parser.resolve()).equals(inner);
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseFailure('b', message: '"a" expected');
      check(parser).parseFailure('');
    });
    test('undefined', () {
      final parser = undefined<String>();
      check(parser).parseFailure('', message: 'undefined parser');
      check(parser).parseFailure('a', message: 'undefined parser');
      parser.set(char('a'));
      check(parser).parseSuccess('a', result: 'a');
    });
    test('cyclic isEqualTo symmetry and accuracy', () {
      final a1 = undefined<Object>();
      a1.set(char('a') & a1);
      final b1 = undefined<Object>();
      final b2 = undefined<Object>();
      b2.set(char('b'));
      b1.set(char('a') & b2);
      check(a1.isEqualTo(b1)).isFalse;
      check(b1.isEqualTo(a1)).isFalse;

      final s1 = undefined<Object>();
      s1.set(s1);
      final s2 = undefined<Object>();
      s2.set(char('a'));
      final s3 = undefined<Object>();
      s3.set(s2);
      check(s1.isEqualTo(s3)).isFalse;
      check(s3.isEqualTo(s1)).isFalse;

      final loop1 = undefined<Object>();
      loop1.set(loop1);
      final loop2a = undefined<Object>();
      final loop2b = undefined<Object>();
      loop2a.set(loop2b);
      loop2b.set(loop2a);
      check(loop1).isDeepEqualTo(loop2a);

      final rec1 = undefined<Object>();
      rec1.set(char('a') & rec1);
      final rec2 = undefined<Object>();
      rec2.set(char('a') & rec2);
      check(rec1).isDeepEqualTo(rec2);
    });
    test('isEqualTo with explicit seen set', () {
      final p1 = char('a') & char('b');
      final p2 = char('a') & char('b');
      final p3 = char('a') & char('c');
      final p4 = char('a') & char('b') & char('c');
      // ignore: deprecated_member_use_from_same_package
      check(p1.isEqualTo(p2, <Parser>{})).isTrue;
      // ignore: deprecated_member_use_from_same_package
      check(p1.isEqualTo(p3, <Parser>{})).isFalse;
      // ignore: deprecated_member_use_from_same_package
      check(p1.isEqualTo(p4, <Parser>{})).isFalse;
    });
    test('shared subparser DAG isEqualTo accuracy', () {
      final x = char('a').star();
      final y = char('a').star();
      final z = char('b').star();
      check(seq2(x, x)).isDeepEqualTo(seq2(y, y));
      check(seq2(x, x).isEqualTo(seq2(y, z))).isFalse;
      check(seq2(y, z).isEqualTo(seq2(x, x))).isFalse;
    });
  });
  group('skip', () {
    final inner = digit();
    final before = char('<');
    final after = char('>');
    group('none', () {
      final parser = inner.skip();
      expectParserInvariants(parser);
      test('default', () {
        check(parser.children).matchesInOrder([
          .it()..isA<EpsilonParser<void>>(),
          .it()..equals(inner),
          .it()..isA<EpsilonParser<void>>(),
        ]);
        check(parser).parseSuccess('1', result: '1');
        check(parser).parseSuccess('2', result: '2');
        check(parser).parseFailure('', message: 'digit expected');
      });
    });
    group('before', () {
      final parser = inner.skip(before: before);
      expectParserInvariants(parser);
      test('default', () {
        check(parser.children).matchesInOrder([
          .it()..equals(before),
          .it()..equals(inner),
          .it()..isA<EpsilonParser<void>>(),
        ]);
        check(parser).parseSuccess('<1', result: '1');
        check(parser).parseSuccess('<2', result: '2');
        check(parser).parseFailure('', message: '"<" expected');
        check(parser).parseFailure('1', message: '"<" expected');
        check(parser).parseFailure('<', message: 'digit expected', position: 1);
        check(parser)
            .parseFailure('<a', message: 'digit expected', position: 1);
      });
    });
    group('after', () {
      final parser = inner.skip(after: after);
      expectParserInvariants(parser);
      test('default', () {
        check(parser.children).matchesInOrder([
          .it()..isA<EpsilonParser<void>>(),
          .it()..equals(inner),
          .it()..equals(after),
        ]);
        check(parser).parseSuccess('1>', result: '1');
        check(parser).parseSuccess('2>', result: '2');
        check(parser).parseFailure('', message: 'digit expected');
        check(parser).parseFailure('1', message: '">" expected', position: 1);
        check(parser).parseFailure('1!', message: '">" expected', position: 1);
        check(parser).parseFailure('>', message: 'digit expected');
        check(parser).parseFailure('a>', message: 'digit expected');
      });
    });
    group('before & after', () {
      final parser = inner.skip(before: before, after: after);
      expectParserInvariants(parser);
      test('default', () {
        check(parser.children).deepEquals([before, inner, after]);
        check(parser).parseSuccess('<1>', result: '1');
        check(parser).parseSuccess('<2>', result: '2');
        check(parser).parseFailure('', message: '"<" expected');
        check(parser).parseFailure('1', message: '"<" expected');
        check(parser).parseFailure('1>', message: '"<" expected');
        check(parser).parseFailure('1!', message: '"<" expected');
        check(parser).parseFailure('<', message: 'digit expected', position: 1);
        check(parser).parseFailure('<1', message: '">" expected', position: 2);
        check(parser).parseFailure('<1!', message: '">" expected', position: 2);
      });
    });
  });
}
