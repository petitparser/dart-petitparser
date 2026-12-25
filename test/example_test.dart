import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:test/scaffolding.dart';

import '../example/calc.dart';
import 'utils/checks.dart';

void main() {
  final identifier = letter().seq(word().star()).flatten();
  final number = char('-')
      .optional()
      .seq(digit().plus())
      .seq(char('.').seq(digit().plus()).optional())
      .flatten();
  final quoted = char('"').seq(char('"').neg().star()).seq(char('"')).flatten();
  final keyword = string('return')
      .seq(whitespace().plusString())
      .seq(identifier.or(number).or(quoted))
      .map((list) => list.last);
  final javadoc = string('/**')
      .seq(string('*/').neg().star())
      .seq(string('*/'))
      .flatten();
  final multiLine = string('"""')
      .seq(
        [
          string(r'\"""'),
          any(),
        ].toChoiceParser().starLazy(string('"""')).flatten(),
      )
      .seq(string('"""'))
      .pick(1);
  test('valid identifier', () {
    check(identifier).parse('a').isSuccess
      ..isAtEnd
      ..value.equals('a');
    check(identifier).parse('a1').isSuccess
      ..isAtEnd
      ..value.equals('a1');
    check(identifier).parse('a12').isSuccess
      ..isAtEnd
      ..value.equals('a12');
    check(identifier).parse('ab').isSuccess
      ..isAtEnd
      ..value.equals('ab');
    check(identifier).parse('a1b').isSuccess
      ..isAtEnd
      ..value.equals('a1b');
  });
  test('incomplete identifier', () {
    check(identifier).parse('a=').isSuccess
      ..position.equals(1)
      ..value.equals('a');
    check(identifier).parse('a1-').isSuccess
      ..position.equals(2)
      ..value.equals('a1');
    check(identifier).parse('a12+').isSuccess
      ..position.equals(3)
      ..value.equals('a12');
    check(identifier).parse('ab ').isSuccess
      ..position.equals(2)
      ..value.equals('ab');
  });
  test('invalid identifier', () {
    check(identifier).parse('').isFailure
      ..isAtStart
      ..message.equals('letter expected');
    check(identifier).parse('1').isFailure
      ..isAtStart
      ..message.equals('letter expected');
    check(identifier).parse('1a').isFailure
      ..isAtStart
      ..message.equals('letter expected');
  });
  test('positive number', () {
    check(number).parse('1').isSuccess
      ..isAtEnd
      ..value.equals('1');
    check(number).parse('12').isSuccess
      ..isAtEnd
      ..value.equals('12');
    check(number).parse('12.3').isSuccess
      ..isAtEnd
      ..value.equals('12.3');
    check(number).parse('12.34').isSuccess
      ..isAtEnd
      ..value.equals('12.34');
  });
  test('negative number', () {
    check(number).parse('-1').isSuccess
      ..isAtEnd
      ..value.equals('-1');
    check(number).parse('-12').isSuccess
      ..isAtEnd
      ..value.equals('-12');
    check(number).parse('-12.3').isSuccess
      ..isAtEnd
      ..value.equals('-12.3');
    check(number).parse('-12.34').isSuccess
      ..isAtEnd
      ..value.equals('-12.34');
  });
  test('incomplete number', () {
    check(number).parse('1..').isSuccess
      ..position.equals(1)
      ..value.equals('1');
    check(number).parse('12-').isSuccess
      ..position.equals(2)
      ..value.equals('12');
    check(number).parse('12.3.').isSuccess
      ..position.equals(4)
      ..value.equals('12.3');
    check(number).parse('12.34.').isSuccess
      ..position.equals(5)
      ..value.equals('12.34');
  });
  test('invalid number', () {
    check(number).parse('').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(number).parse('-').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(number).parse('-x').isFailure
      ..position.equals(1)
      ..message.equals('digit expected');
    check(number).parse('.').isFailure
      ..isAtStart
      ..message.equals('digit expected');
    check(number).parse('.1').isFailure
      ..isAtStart
      ..message.equals('digit expected');
  });
  test('valid string', () {
    check(quoted).parse('""').isSuccess
      ..isAtEnd
      ..value.equals('""');
    check(quoted).parse('"a"').isSuccess
      ..isAtEnd
      ..value.equals('"a"');
    check(quoted).parse('"ab"').isSuccess
      ..isAtEnd
      ..value.equals('"ab"');
    check(quoted).parse('"abc"').isSuccess
      ..isAtEnd
      ..value.equals('"abc"');
  });
  test('incomplete string', () {
    check(quoted).parse('""x').isSuccess
      ..position.equals(2)
      ..value.equals('""');
    check(quoted).parse('"a"x').isSuccess
      ..position.equals(3)
      ..value.equals('"a"');
    check(quoted).parse('"ab"x').isSuccess
      ..position.equals(4)
      ..value.equals('"ab"');
    check(quoted).parse('"abc"x').isSuccess
      ..position.equals(5)
      ..value.equals('"abc"');
  });
  test('invalid string', () {
    check(quoted).parse('"').isFailure
      ..position.equals(1)
      ..message.equals('"\\"" expected');
    check(quoted).parse('"a').isFailure
      ..position.equals(2)
      ..message.equals('"\\"" expected');
    check(quoted).parse('"ab').isFailure
      ..position.equals(3)
      ..message.equals('"\\"" expected');
    check(quoted).parse('a"').isFailure
      ..isAtStart
      ..message.equals('"\\"" expected');
    check(quoted).parse('ab"').isFailure
      ..isAtStart
      ..message.equals('"\\"" expected');
  });
  test('return statement', () {
    check(keyword).parse('return f').isSuccess
      ..isAtEnd
      ..value.equals('f');
    check(keyword).parse('return  f').isSuccess
      ..isAtEnd
      ..value.equals('f');
    check(keyword).parse('return foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(keyword).parse('return    foo').isSuccess
      ..isAtEnd
      ..value.equals('foo');
    check(keyword).parse('return 1').isSuccess
      ..isAtEnd
      ..value.equals('1');
    check(keyword).parse('return  1').isSuccess
      ..isAtEnd
      ..value.equals('1');
    check(keyword).parse('return -2.3').isSuccess
      ..isAtEnd
      ..value.equals('-2.3');
    check(keyword).parse('return    -2.3').isSuccess
      ..isAtEnd
      ..value.equals('-2.3');
    check(keyword).parse('return "a"').isSuccess
      ..isAtEnd
      ..value.equals('"a"');
    check(keyword).parse('return  "a"').isSuccess
      ..isAtEnd
      ..value.equals('"a"');
  });
  test('invalid statement', () {
    check(keyword).parse('retur f').isFailure
      ..isAtStart
      ..message.equals('"return" expected');
    check(keyword).parse('return1').isFailure
      ..position.equals(6)
      ..message.equals('whitespace expected');
    check(keyword).parse('return  _').isFailure
      ..position.equals(8)
      ..message.equals('"\\"" expected');
  });
  test('javadoc', () {
    check(javadoc).parse('/** foo */').isSuccess
      ..isAtEnd
      ..value.equals('/** foo */');
    check(javadoc).parse('/** * * */').isSuccess
      ..isAtEnd
      ..value.equals('/** * * */');
  });
  test('multiline', () {
    check(multiLine).parse(r'"""abc"""').isSuccess
      ..isAtEnd
      ..value.equals(r'abc');
    check(multiLine).parse(r'"""abc\n"""').isSuccess
      ..isAtEnd
      ..value.equals(r'abc\n');
    check(multiLine).parse(r'"""abc\"""def"""').isSuccess
      ..isAtEnd
      ..value.equals(r'abc\"""def');
  });
  group('calc', () {
    final parser = buildParser();
    group('parse', () {
      test('integer', () {
        check(parser).parse('42').isSuccess
          ..isAtEnd
          ..value.equals(42);
      });
      test('float', () {
        check(parser).parse('3.14').isSuccess
          ..isAtEnd
          ..value.equals(3.14);
      });
      test('scientific notation', () {
        check(parser).parse('1.5e3').isSuccess
          ..isAtEnd
          ..value.equals(1500);
        check(parser).parse('2.5E-2').isSuccess
          ..isAtEnd
          ..value.equals(0.025);
      });
      test('negative number', () {
        check(parser).parse('-5').isSuccess
          ..isAtEnd
          ..value.equals(-5);
      });
      test('prefix negation', () {
        check(parser).parse('--5').isSuccess
          ..isAtEnd
          ..value.equals(5);
      });
      test('parentheses', () {
        check(parser).parse('(42)').isSuccess
          ..isAtEnd
          ..value.equals(42);
        check(parser).parse('((42))').isSuccess
          ..isAtEnd
          ..value.equals(42);
      });
      test('addition', () {
        check(parser).parse('1 + 2').isSuccess
          ..isAtEnd
          ..value.equals(3);
        check(parser).parse('1 + 2 + 3').isSuccess
          ..isAtEnd
          ..value.equals(6);
      });
      test('subtraction', () {
        check(parser).parse('5 - 2').isSuccess
          ..isAtEnd
          ..value.equals(3);
        check(parser).parse('10 - 3 - 2').isSuccess
          ..isAtEnd
          ..value.equals(5);
      });
      test('multiplication', () {
        check(parser).parse('3 * 4').isSuccess
          ..isAtEnd
          ..value.equals(12);
        check(parser).parse('2 * 3 * 4').isSuccess
          ..isAtEnd
          ..value.equals(24);
      });
      test('division', () {
        check(parser).parse('12 / 3').isSuccess
          ..isAtEnd
          ..value.equals(4);
        check(parser).parse('24 / 4 / 2').isSuccess
          ..isAtEnd
          ..value.equals(3);
      });
      test('power', () {
        check(parser).parse('2 ^ 3').isSuccess
          ..isAtEnd
          ..value.equals(8);
        check(parser).parse('2 ^ 2 ^ 3').isSuccess
          ..isAtEnd
          ..value.equals(256);
        check(parser).parse('2 ^ -3').isSuccess
          ..isAtEnd
          ..value.equals(0.125);
        check(parser).parse('-2 ^ -3').isSuccess
          ..isAtEnd
          ..value.equals(-0.125);
        check(parser).parse('2 ^ -2 ^ 3').isSuccess
          ..isAtEnd
          ..value.equals(0.00390625);
        check(parser).parse('2 ^ --3').isSuccess
          ..isAtEnd
          ..value.equals(8);
      });
      test('precedence', () {
        check(parser).parse('1 + 2 * 3').isSuccess
          ..isAtEnd
          ..value.equals(7);
        check(parser).parse('(1 + 2) * 3').isSuccess
          ..isAtEnd
          ..value.equals(9);
        check(parser).parse('2 * 3 ^ 2').isSuccess
          ..isAtEnd
          ..value.equals(18);
        check(parser).parse('-2 ^ 2').isSuccess
          ..isAtEnd
          ..value.equals(-4);
        check(parser).parse('(-2) ^ 2').isSuccess
          ..isAtEnd
          ..value.equals(4);
        check(parser).parse('-2 * (3 + 4)').isSuccess
          ..isAtEnd
          ..value.equals(-14);
      });
      test('whitespace', () {
        check(parser).parse('  1   +   2  ').isSuccess
          ..isAtEnd
          ..value.equals(3);
      });
    });
    group('failure & caret position', () {
      void expectFailureWithCaret(
        String input,
        int expectedPosition,
        String expectedMessage,
      ) {
        check(parser).parse(input).isFailure
          ..position.equals(expectedPosition)
          ..message.equals(expectedMessage);
        final result = parser.parse(input);
        check(result).isFailure;
        final failure = result as Failure;
        final caretLine = '${' ' * failure.position}^-- ${failure.message}';
        check(caretLine.indexOf('^')).equals(expectedPosition);
        check(caretLine)
            .equals('${' ' * expectedPosition}^-- $expectedMessage');
      }

      test('empty input', () {
        expectFailureWithCaret('', 0, 'number expected');
      });
      test('invalid character at start', () {
        expectFailureWithCaret('abc', 0, 'number expected');
      });
      test('leading space with invalid character', () {
        expectFailureWithCaret('  x', 2, 'number expected');
      });
      test('missing operand after operator', () {
        expectFailureWithCaret('1 + ', 2, 'end of input expected');
        expectFailureWithCaret('2 ^ -', 2, 'end of input expected');
      });
      test('invalid trailing token', () {
        expectFailureWithCaret('1 + 2 x', 6, 'end of input expected');
      });
      test('unclosed parenthesis', () {
        expectFailureWithCaret('(1 + 2', 0, 'number expected');
      });
    });
  });
}
