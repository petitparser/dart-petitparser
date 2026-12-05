import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import 'utils/assertions.dart';
import 'utils/checks.dart';

void main() {
  group('cast', () {
    checkParserInvariants(any().cast<String>());
    test('default', () {
      final parser = digit().map(int.parse).cast<num>();
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals(1);
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
  });
  group('castList', () {
    checkParserInvariants(any().star().castList<String>());
    test('default', () {
      final parser = digit().map(int.parse).repeat(3).castList<num>();
      check(parser).parse('123').isSuccess
        ..isAtEnd
        ..value.deepEquals(<num>[1, 2, 3]);
      check(parser).parse('abc').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
  });
  group('constant', () {
    final parser = digit().constant(42);
    checkParserInvariants(parser);
    test('default', () {
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals(42);
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      final same = digit().constant(42);
      final different = digit().constant(43);
      check(parser)
        ..isDeepEqualTo(same)
        ..not(.it()..isDeepEqualTo(different));
    });
  });
  group('continuation', () {
    checkParserInvariants(
      any().callCC<String>((continuation, context) => continuation(context)),
    );
    test('delegation', () {
      final parser = digit().callCC<String>(
        (continuation, context) => continuation(context),
      );
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
    test('diversion', () {
      final parser = digit().callCC<String>(
        (continuation, context) => letter().parseOn(context),
      );
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('1').isFailure
        ..isAtStart
        ..message.equals('letter expected');
    });
    test('resume', () {
      final continuations = <ContinuationFunction<Object>>[];
      final contexts = <Context>[];
      final parser = digit().callCC((continuation, context) {
        continuations.add(continuation);
        contexts.add(context);
        // we have to return something for now
        return context.failure('Abort');
      });
      // execute the parser twice to collect the continuations
      check(parser.parse('1')).isFailure.isAtStart;
      check(parser.parse('a')).isFailure.isAtStart;
      // later we can execute the captured continuations
      check(continuations[0](contexts[0])).isSuccess.isAtEnd;
      check(continuations[1](contexts[1])).isFailure.isAtStart;
      // of course the continuations can be resumed multiple times
      check(continuations[0](contexts[0])).isSuccess.isAtEnd;
      check(continuations[1](contexts[1])).isFailure.isAtStart;
    });
    test('success', () {
      final parser = digit().callCC<String>(
        (continuation, context) => context.success('success'),
      );
      check(parser).parse('1').isSuccess
        ..isAtStart
        ..value.equals('success');
      check(parser).parse('a').isSuccess
        ..isAtStart
        ..value.equals('success');
    });
    test('failure', () {
      final parser = digit().callCC<String>(
        (continuation, context) => context.failure('failure'),
      );
      check(parser).parse('1').isFailure
        ..isAtStart
        ..message.equals('failure');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('failure');
    });
    test('equality', () {
      Result<String> h1(ContinuationFunction<String> f, Context c) => f(c);
      Result<String> h2(ContinuationFunction<String> f, Context c) => f(c);
      check(digit().callCC<String>(h1).isEqualTo(digit().callCC<String>(h1)))
          .isTrue;
      check(digit().callCC<String>(h1).isEqualTo(digit().callCC<String>(h2)))
          .isFalse;
    });
  });
  group('flatten', () {
    checkParserInvariants(any().flatten());
    test('default', () {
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
      final parser = digit()
          .star()
          .flatten()
          .plusSeparated(char(','))
          .flatten();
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
      check(digit().flatten().isEqualTo(digit().flatten(message: 'num')))
          .isFalse;
      check(
        digit().flatten(message: 'a').isEqualTo(digit().flatten(message: 'a')),
      ).isTrue;
    });
  });
  group('map', () {
    checkParserInvariants(any().map((a) => a));
    test('default', () {
      final parser = digit().map(
        (each) => each.codeUnitAt(0) - '0'.codeUnitAt(0),
      );
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals(1);
      check(parser).parse('4').isSuccess
        ..isAtEnd
        ..value.equals(4);
      check(parser).parse('9').isSuccess
        ..isAtEnd
        ..value.equals(9);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
    });
    test('without side-effects', () {
      final effects = <String>[];
      final parser = digit().map(effects.add, hasSideEffects: false);
      check(parser.fastParseOn('1', 0)).equals(1);
      check(effects).isEmpty;
    });
    test('with side-effects', () {
      final effects = <String>[];
      final parser = digit().map(effects.add, hasSideEffects: true);
      check(parser.fastParseOn('1', 0)).equals(1);
      check(effects).deepEquals(['1']);
      check(parser).not(
        .it()..isDeepEqualTo(digit().map(effects.add, hasSideEffects: false)),
      );
    });
  });
  group('permute', () {
    checkParserInvariants(any().star().permute([-1, 1]));
    test('from start', () {
      final parser = digit().seq(letter()).permute([1, 0]);
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', '1']);
      check(parser).parse('2b').isSuccess
        ..isAtEnd
        ..value.deepEquals(['b', '2']);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('12').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
    });
    test('from end', () {
      final parser = digit().seq(letter()).permute([-1, 0]);
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', '1']);
      check(parser).parse('2b').isSuccess
        ..isAtEnd
        ..value.deepEquals(['b', '2']);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('12').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
    });
    test('repeated', () {
      final parser = digit().seq(letter()).permute([1, 1]);
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', 'a']);
      check(parser).parse('2b').isSuccess
        ..isAtEnd
        ..value.deepEquals(['b', 'b']);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('12').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
    });
    test('equality and immutability', () {
      final indexes = [1, 0];
      final parser = digit().seq(letter()).permute(indexes);
      indexes[0] = 0;
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.deepEquals(['a', '1']);
      check(parser)
        ..isDeepEqualTo(digit().seq(letter()).permute([1, 0]))
        ..not(.it()..isDeepEqualTo(digit().seq(letter()).permute([0, 1])));
    });
  });
  group('pick', () {
    checkParserInvariants(any().star().pick(-1));
    test('from start', () {
      final parser = digit().seq(letter()).pick(1);
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('2b').isSuccess
        ..isAtEnd
        ..value.equals('b');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('12').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
    });
    test('from end', () {
      final parser = digit().seq(letter()).pick(-1);
      check(parser).parse('1a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('2b').isSuccess
        ..isAtEnd
        ..value.equals('b');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('1').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser).parse('12').isFailure
        ..position.equals(1)
        ..message.equals('letter expected');
      check(parser)
        ..not(.it()..isDeepEqualTo(digit().seq(letter()).pick(0)))
        ..isDeepEqualTo(digit().seq(letter()).pick(-1));
    });
  });
  group('token', () {
    checkParserInvariants(any().token());
    test('default', () {
      final parser = digit().plus().token();
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('a').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      final token = parser.parse('123').value;
      check(token)
        ..value.deepEquals(['1', '2', '3'])
        ..buffer.equals('123')
        ..start.equals(0)
        ..stop.equals(3)
        ..length.equals(3)
        ..stringRepresentation.isCustomToString(
          rest: ['Token', '[1:1]: [1, 2, 3]'],
        );
      check(token.input).equals('123');
      check(token.startLocation).equals((line: 1, column: 1));
      check(token.stopLocation).equals((line: 1, column: 4));
      // ignore: deprecated_member_use_from_same_package
      check(token.line).equals(1);
      // ignore: deprecated_member_use_from_same_package
      check(token.column).equals(1);
    });
    const buffer = '1\r12\r\n123\n1234';
    final parser = any().map((value) => value.codeUnitAt(0)).token().star();
    final result = parser.parse(buffer).value;
    test('value', () {
      final expected = [49, 13, 49, 50, 13, 10, 49, 50, 51, 10, 49, 50, 51, 52];
      check(result.map((token) => token.value)).deepEquals(expected);
    });
    test('buffer', () {
      final expected = List.filled(buffer.length, buffer);
      check(result.map((token) => token.buffer)).deepEquals(expected);
    });
    test('start', () {
      final expected = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13];
      check(result.map((token) => token.start)).deepEquals(expected);
    });
    test('stop', () {
      final expected = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14];
      check(result.map((token) => token.stop)).deepEquals(expected);
    });
    test('length', () {
      final expected = List.filled(buffer.length, 1);
      check(result.map((token) => token.length)).deepEquals(expected);
    });
    test('startLocation', () {
      const expected = [
        (line: 1, column: 1),
        (line: 1, column: 2),
        (line: 2, column: 1),
        (line: 2, column: 2),
        (line: 2, column: 3),
        (line: 2, column: 4),
        (line: 3, column: 1),
        (line: 3, column: 2),
        (line: 3, column: 3),
        (line: 3, column: 4),
        (line: 4, column: 1),
        (line: 4, column: 2),
        (line: 4, column: 3),
        (line: 4, column: 4),
      ];
      check(result.map((token) => token.startLocation)).deepEquals(expected);
    });
    test('stopLocation', () {
      const expected = [
        (line: 1, column: 2),
        (line: 2, column: 1),
        (line: 2, column: 2),
        (line: 2, column: 3),
        (line: 2, column: 4),
        (line: 3, column: 1),
        (line: 3, column: 2),
        (line: 3, column: 3),
        (line: 3, column: 4),
        (line: 4, column: 1),
        (line: 4, column: 2),
        (line: 4, column: 3),
        (line: 4, column: 4),
        (line: 4, column: 5),
      ];
      check(result.map((token) => token.stopLocation)).deepEquals(expected);
    });
    test('line', () {
      final expected = [1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4];
      // ignore: deprecated_member_use_from_same_package
      check(result.map((token) => token.line)).deepEquals(expected);
    });
    test('column', () {
      final expected = [1, 2, 1, 2, 3, 4, 1, 2, 3, 4, 1, 2, 3, 4];
      // ignore: deprecated_member_use_from_same_package
      check(result.map((token) => token.column)).deepEquals(expected);
    });
    test('input', () {
      final expected = [
        '1',
        '\r',
        '1',
        '2',
        '\r',
        '\n',
        '1',
        '2',
        '3',
        '\n',
        '1',
        '2',
        '3',
        '4',
      ];
      check(result.map((token) => token.input)).deepEquals(expected);
    });
    group('join', () {
      test('normal', () {
        final joined = Token.join(result);
        check(joined).isA<Token<List<int>>>()
          ..value.deepEquals([
            49,
            13,
            49,
            50,
            13,
            10,
            49,
            50,
            51,
            10,
            49,
            50,
            51,
            52,
          ])
          ..buffer.equals(buffer)
          ..start.equals(0)
          ..stop.equals(buffer.length);
      });
      test('reverse order', () {
        final joined = Token.join(result.reversed);
        check(joined).isA<Token<List<int>>>()
          ..value.deepEquals([
            52,
            51,
            50,
            49,
            10,
            51,
            50,
            49,
            10,
            13,
            50,
            49,
            13,
            49,
          ])
          ..buffer.equals(buffer)
          ..start.equals(0)
          ..stop.equals(buffer.length);
      });
      test('empty', () {
        check(() => Token.join([])).throws<ArgumentError>();
      });
      test('different buffer', () {
        const token = [Token(12, '12', 0, 2), Token(32, '32', 0, 2)];
        check(() => Token.join(token)).throws<ArgumentError>();
      });
    });
    test('map', () {
      const token = Token('42', ' 42 ', 1, 3);
      final mapped = token.map(int.parse);
      check(mapped)
        ..value.equals(42)
        ..buffer.equals(' 42 ')
        ..start.equals(1)
        ..stop.equals(3);
    });
    test('assertions', () {
      check(() => Token('a', 'abc', -1, 1)).throws<AssertionError>();
      check(() => Token('a', 'abc', 2, 1)).throws<AssertionError>();
      check(() => Token('a', 'abc', 0, 4)).throws<AssertionError>();
    }, skip: !hasAssertionsEnabled());
    test('unique', () {
      check({...result}).length.equals(result.length);
    });
    test('equals', () {
      for (var i = 0; i < result.length; i++) {
        for (var j = 0; j < result.length; j++) {
          if (i == j) {
            check(result[i]).equals(result[j]);
            check(result[i].hashCode).equals(result[j].hashCode);
          } else {
            check(result[i]).not(.it()..equals(result[j]));
            check(result[i].hashCode).not(.it()..equals(result[j].hashCode));
          }
        }
      }
    });
  });
  group('trim', () {
    checkParserInvariants(any().trim(char('a'), char('b')));
    test('default', () {
      final parser = char('a').trim();
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse(' a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a ').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse(' a ').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('  a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a  ').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('  a  ').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('b').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse(' b').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('  b').isFailure
        ..position.equals(2)
        ..message.equals('"a" expected');
    });
    test('custom both', () {
      final parser = char('a').trim(char('*'));
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('*a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a*').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('*a*').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('**a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a**').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('**a**').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('b').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('*b').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('**b').isFailure
        ..position.equals(2)
        ..message.equals('"a" expected');
    });
    test('custom left and right', () {
      final parser = char('a').trim(char('*'), char('#'));
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('*a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a#').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('*a#').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('**a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('a##').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('**a##').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('b').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('*b').isFailure
        ..position.equals(1)
        ..message.equals('"a" expected');
      check(parser).parse('**b').isFailure
        ..position.equals(2)
        ..message.equals('"a" expected');
      check(parser).parse('#a').isFailure
        ..isAtStart
        ..message.equals('"a" expected');
      check(parser).parse('a*').isSuccess
        ..position.equals(1)
        ..value.equals('a');
    });
  });
  group('where', () {
    checkParserInvariants(any().where((value) => true));
    checkParserInvariants(any().where((value) => true, message: 'unexpected'));
    test('default', () {
      final parser = any().where((value) => value == '*');
      check(parser).parse('*').isSuccess
        ..isAtEnd
        ..value.equals('*');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('input expected');
      check(parser).parse('!').isFailure
        ..isAtStart
        ..message.equals('unexpected "!"');
    });
    test('with message', () {
      final parser = any().where(
        (value) => value == '*',
        message: 'star expected',
      );
      check(parser).parse('*').isSuccess
        ..isAtEnd
        ..value.equals('*');
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('input expected');
      check(parser).parse('!').isFailure
        ..isAtStart
        ..message.equals('star expected');
    });
    test('with factory', () {
      final parser = digit()
          .plus()
          .flatten()
          .map(int.parse)
          .where(
            (value) => value % 7 == 0,
            factory: (context, success) =>
                context.failure('${success.value} is not divisible by 7'),
          );
      check(parser).parse('7').isSuccess
        ..isAtEnd
        ..value.equals(7);
      check(parser).parse('14').isSuccess
        ..isAtEnd
        ..value.equals(14);
      check(parser).parse('861').isSuccess
        ..isAtEnd
        ..value.equals(861);
      check(parser).parse('').isFailure
        ..isAtStart
        ..message.equals('digit expected');
      check(parser).parse('865').isFailure
        ..isAtStart
        ..message.equals('865 is not divisible by 7');
    });
    test('copy preserves concrete type', () {
      final parser = WhereParser<String>(
        any(),
        (value) => true,
        (context, success) => context.failure('err'),
      );
      final copy = parser.copy();
      check(copy).isA<WhereParser<String>>();
      check(copy).parse('x').isSuccess
        ..isAtEnd
        ..value.equals('x');
    });
    test('structural equality', () {
      bool isEvenDigit(String s) => int.parse(s).isEven;
      bool isOddDigit(String s) => int.parse(s).isOdd;
      Failure customFactory(Context context, Success<String> success) =>
          context.failure('custom');

      final p1 = digit().where(isEvenDigit);
      final p2 = digit().where(isEvenDigit);
      final p3 = digit().where(isEvenDigit, message: 'even');
      final p4 = digit().where(isEvenDigit, message: 'even');
      final p5 = digit().where(isEvenDigit, message: 'other');
      final p6 = digit().where(isEvenDigit, factory: customFactory);
      final p7 = digit().where(isOddDigit);

      check(p1)
        ..isDeepEqualTo(p2)
        ..not(.it()..isDeepEqualTo(p3))
        ..not(.it()..isDeepEqualTo(p7));
      check(p3)
        ..isDeepEqualTo(p4)
        ..not(.it()..isDeepEqualTo(p5))
        ..not(.it()..isDeepEqualTo(p6));
    });
  });
}
