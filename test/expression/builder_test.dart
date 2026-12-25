import 'dart:math' as math;

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import '../utils/checks.dart';

Parser buildParser() {
  final builder = ExpressionBuilder<Object>();
  builder.primitive(
    digit()
        .plus()
        .seq(char('.').seq(digit().plus()).optional())
        .flatten(message: 'number expected')
        .trim(),
  );
  builder
    ..wrapper(
      char('(').trim(),
      char(')').trim(),
      (left, value, right) => [left, value, right],
    )
    ..wrapper(
      string('sqrt(').trim(),
      char(')').trim(),
      (left, value, right) => [left, value, right],
    );
  builder.group()
    ..postfix(string('++').trim(), (a, op) => [a, op])
    ..postfix(string('--').trim(), (a, op) => [a, op]);
  builder.group().right(char('^').trim(), (a, op, b) => [a, op, b]);
  builder.group().prefix(char('-').trim(), (op, a) => [op, a]);
  builder.group()
    ..left(char('*').trim(), (a, op, b) => [a, op, b])
    ..left(char('/').trim(), (a, op, b) => [a, op, b]);
  builder.group()
    ..left(char('+').trim(), (a, op, b) => [a, op, b])
    ..left(char('-').trim(), (a, op, b) => [a, op, b]);
  return builder.build().end();
}

Parser<num> buildEvaluator() {
  final builder = ExpressionBuilder<num>();
  builder.primitive(
    digit()
        .plus()
        .seq(char('.').seq(digit().plus()).optional())
        .flatten(message: 'number expected')
        .trim()
        .map(num.parse),
  );
  builder
    ..wrapper(char('(').trim(), char(')').trim(), (left, value, right) => value)
    ..wrapper(
      string('sqrt(').trim(),
      char(')').trim(),
      (left, value, right) => math.sqrt(value),
    );
  builder.group()
    ..postfix(string('++').trim(), (a, op) => ++a)
    ..postfix(string('--').trim(), (a, op) => --a);
  builder.group().right(char('^').trim(), (a, op, b) => math.pow(a, b));
  builder.group().prefix(char('-').trim(), (op, a) => -a);
  builder.group()
    ..left(char('*').trim(), (a, op, b) => a * b)
    ..left(char('/').trim(), (a, op, b) => a / b);
  builder.group()
    ..left(char('+').trim(), (a, op, b) => a + b)
    ..left(char('-').trim(), (a, op, b) => a - b);
  return builder.build().end();
}

void main() {
  const epsilon = 1e-5;
  final parser = buildParser();
  final evaluator = buildEvaluator();
  group('add', () {
    test('parser', () {
      check(parser).parse('1 + 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['1', '+', '2']);
      check(parser).parse('1 + 2 + 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['1', '+', '2'],
          '+',
          '3',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('1 + 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('2 + 1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('1 + 2.3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3.3, epsilon);
      check(evaluator).parse('2.3 + 1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3.3, epsilon);
      check(evaluator).parse('1 + -2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
      check(evaluator).parse('-2 + 1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
    });
    test('evaluator many', () {
      check(evaluator).parse('1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('1 + 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('1 + 2 + 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(6, epsilon);
      check(evaluator).parse('1 + 2 + 3 + 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(10, epsilon);
      check(evaluator).parse('1 + 2 + 3 + 4 + 5').isSuccess
        ..isAtEnd
        ..value.isCloseTo(15, epsilon);
    });
    test('error', () {
      check(evaluator).parse('1 +').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(evaluator).parse('1 + 2 +').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
    });
  });
  group('sub', () {
    test('parser', () {
      check(parser).parse('1 - 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['1', '-', '2']);
      check(parser).parse('1 - 2 - 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['1', '-', '2'],
          '-',
          '3',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('1 - 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
      check(evaluator).parse('1.2 - 1.2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('1 - -2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('-1 - -2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
    });
    test('evaluator many', () {
      check(evaluator).parse('1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('1 - 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
      check(evaluator).parse('1 - 2 - 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-4, epsilon);
      check(evaluator).parse('1 - 2 - 3 - 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-8, epsilon);
      check(evaluator).parse('1 - 2 - 3 - 4 - 5').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-13, epsilon);
    });
    test('error', () {
      check(evaluator).parse('1 -').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(evaluator).parse('1 - 2 -').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
    });
  });
  group('mul', () {
    test('parser', () {
      check(parser).parse('1 * 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['1', '*', '2']);
      check(parser).parse('1 * 2 * 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['1', '*', '2'],
          '*',
          '3',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('2 * 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(6, epsilon);
      check(evaluator).parse('2 * -4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-8, epsilon);
    });
    test('evaluator many', () {
      check(evaluator).parse('1 * 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
      check(evaluator).parse('1 * 2 * 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(6, epsilon);
      check(evaluator).parse('1 * 2 * 3 * 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(24, epsilon);
      check(evaluator).parse('1 * 2 * 3 * 4 * 5').isSuccess
        ..isAtEnd
        ..value.isCloseTo(120, epsilon);
    });
    test('error', () {
      check(evaluator).parse('1 *').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(evaluator).parse('1 * 2 *').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
    });
  });
  group('div', () {
    test('parser', () {
      check(parser).parse('1 / 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['1', '/', '2']);
      check(parser).parse('1 / 2 / 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['1', '/', '2'],
          '/',
          '3',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('12 / 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
      check(evaluator).parse('-16 / -4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
    });
    test('evaluator many', () {
      check(evaluator).parse('100 / 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(50, epsilon);
      check(evaluator).parse('100 / 2 / 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(25, epsilon);
      check(evaluator).parse('100 / 2 / 2 / 5').isSuccess
        ..isAtEnd
        ..value.isCloseTo(5, epsilon);
      check(evaluator).parse('100 / 2 / 2 / 5 / 5').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
    });
    test('error', () {
      check(evaluator).parse('1 /').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(evaluator).parse('1 / 2 /').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
    });
  });
  group('pow', () {
    test('parser', () {
      check(parser).parse('1 ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['1', '^', '2']);
      check(parser).parse('1 ^ 2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '1',
          '^',
          ['2', '^', '3'],
        ]);
      check(parser).parse('-1 ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['1', '^', '2'],
        ]);
      check(parser).parse('(-1) ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            '(',
            ['-', '1'],
            ')',
          ],
          '^',
          '2',
        ]);
      check(parser).parse('2 ^ -3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          ['-', '3'],
        ]);
      check(parser).parse('2 ^ -3 ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            '-',
            ['3', '^', '2'],
          ],
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(8, epsilon);
      check(evaluator).parse('-2 ^ 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-4, epsilon);
      check(evaluator).parse('(-2) ^ 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
      check(evaluator).parse('-2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-8, epsilon);
      check(evaluator).parse('(-2) ^ 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-8, epsilon);
      check(evaluator).parse('-2 ^ (-3)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-0.125, epsilon);
      check(evaluator).parse('(-2) ^ (-3)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-0.125, epsilon);
      check(evaluator).parse('2 ^ -3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0.125, epsilon);
      check(evaluator).parse('-2 ^ -3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-0.125, epsilon);
      check(evaluator).parse('2 ^ --3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(8, epsilon);
      check(evaluator).parse('2 ^ -2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(math.pow(2, -8), epsilon);
    });
    test('evaluator many', () {
      check(evaluator).parse('4 ^ 3').isSuccess
        ..isAtEnd
        ..value.isCloseTo(64, epsilon);
      check(evaluator).parse('4 ^ 3 ^ 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(262144, epsilon);
      check(evaluator).parse('4 ^ 3 ^ 2 ^ 1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(262144, epsilon);
      check(evaluator).parse('4 ^ 3 ^ 2 ^ 1 ^ 0').isSuccess
        ..isAtEnd
        ..value.isCloseTo(262144, epsilon);
    });
    test('error', () {
      check(evaluator).parse('1 ^').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(evaluator).parse('1 ^ 2 ^').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
      check(evaluator).parse('2 ^ -').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
    });
  });
  group('parens', () {
    test('parser', () {
      check(parser).parse('(1)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['(', '1', ')']);
      check(parser).parse('(1 + 2)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '(',
          ['1', '+', '2'],
          ')',
        ]);
      check(parser).parse('((1))').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '(',
          ['(', '1', ')'],
          ')',
        ]);
      check(parser).parse('((1 + 2))').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '(',
          [
            '(',
            ['1', '+', '2'],
            ')',
          ],
          ')',
        ]);
      check(parser).parse('2 * (3 + 4)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '*',
          [
            '(',
            ['3', '+', '4'],
            ')',
          ],
        ]);
      check(parser).parse('(2 + 3) * 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            '(',
            ['2', '+', '3'],
            ')',
          ],
          '*',
          '4',
        ]);
      check(parser).parse('6 / (2 + 4)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '6',
          '/',
          [
            '(',
            ['2', '+', '4'],
            ')',
          ],
        ]);
      check(parser).parse('(2 + 6) / 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            '(',
            ['2', '+', '6'],
            ')',
          ],
          '/',
          '2',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('(1)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('(1 + 2)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('((1))').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('((1 + 2))').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('2 * (3 + 4)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(14, epsilon);
      check(evaluator).parse('(2 + 3) * 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(20, epsilon);
      check(evaluator).parse('6 / (2 + 4)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('(2 + 6) / 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
    });
    test('error', () {
      check(evaluator).parse('(').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('()').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('(1').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('((').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('((2').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('((2)').isFailure
        ..isAtStart
        ..message.equals('number expected');
    });
  });
  group('sqrt', () {
    test('parser', () {
      check(parser).parse('sqrt(4)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['sqrt(', '4', ')']);
      check(parser).parse('sqrt(1 + 3)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          'sqrt(',
          ['1', '+', '3'],
          ')',
        ]);
      check(parser).parse('1 + sqrt(16)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '1',
          '+',
          ['sqrt(', '16', ')'],
        ]);
      check(parser).parse('sqrt(sqrt(16))').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          'sqrt(',
          ['sqrt(', '16', ')'],
          ')',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('sqrt(4)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
      check(evaluator).parse('sqrt(1 + 3)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
      check(evaluator).parse('1 + sqrt(16)').isSuccess
        ..isAtEnd
        ..value.isCloseTo(5, epsilon);
      check(evaluator).parse('sqrt(sqrt(16))').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
    });
    test('error', () {
      check(evaluator).parse('sqrt(').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('sqrt()').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('sqrt(1').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('sqrt(sqrt(').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('sqrt(sqrt(1').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('sqrt(sqrt(1)').isFailure
        ..isAtStart
        ..message.equals('number expected');
    });
  });
  group('postfix add', () {
    test('parser', () {
      check(parser).parse('0++').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['0', '++']);
      check(parser).parse('0++++').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['0', '++'],
          '++',
        ]);
      check(parser).parse('0++++++').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            ['0', '++'],
            '++',
          ],
          '++',
        ]);
      check(parser).parse('0+++1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['0', '++'],
          '+',
          '1',
        ]);
      check(parser).parse('0+++++1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            ['0', '++'],
            '++',
          ],
          '+',
          '1',
        ]);
      check(parser).parse('0+++++++1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            [
              ['0', '++'],
              '++',
            ],
            '++',
          ],
          '+',
          '1',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('0++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('0++++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
      check(evaluator).parse('0++++++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('0+++1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(2, epsilon);
      check(evaluator).parse('0+++++1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(3, epsilon);
      check(evaluator).parse('0+++++++1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
    });
    test('error', () {
      check(evaluator).parse('++').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('0+++').isFailure
        ..position.equals(3)
        ..message.equals('end of input expected');
    });
  });
  group('postfix sub', () {
    test('parser', () {
      check(parser).parse('0--').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['0', '--']);
      check(parser).parse('0----').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['0', '--'],
          '--',
        ]);
      check(parser).parse('0------').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            ['0', '--'],
            '--',
          ],
          '--',
        ]);
      check(parser).parse('0---1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['0', '--'],
          '-',
          '1',
        ]);
      check(parser).parse('0-----1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            ['0', '--'],
            '--',
          ],
          '-',
          '1',
        ]);
      check(parser).parse('0-------1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            [
              ['0', '--'],
              '--',
            ],
            '--',
          ],
          '-',
          '1',
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('1--').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('2----').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('3------').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('2---1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('3-----1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('4-------1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
    });
    test('error', () {
      check(evaluator).parse('--').isFailure
        ..position.equals(2)
        ..message.equals('number expected');
      check(evaluator).parse('0---').isFailure
        ..position.equals(3)
        ..message.equals('end of input expected');
    });
  });
  group('negate', () {
    test('parser', () {
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('-1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['-', '1']);
      check(parser).parse('--1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['-', '1'],
        ]);
      check(parser).parse('---1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          [
            '-',
            ['-', '1'],
          ],
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('-1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
      check(evaluator).parse('--1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('---1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
    });
    test('error', () {
      check(evaluator).parse('-').isFailure
        ..position.equals(1)
        ..message.equals('number expected');
      check(evaluator).parse('--').isFailure
        ..position.equals(2)
        ..message.equals('number expected');
      check(evaluator).parse('+2').isFailure
        ..isAtStart
        ..message.equals('number expected');
    });
  });
  group('number', () {
    test('parser', () {
      check(parser).parse('0').isSuccess
        ..isAtEnd
        ..value.equals('0');
      check(parser).parse('0.1').isSuccess
        ..isAtEnd
        ..value.equals('0.1');
      check(parser).parse('-1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['-', '1']);
    });
    test('evaluator', () {
      check(evaluator).parse('0').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('0.0').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0, epsilon);
      check(evaluator).parse('1').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1, epsilon);
      check(evaluator).parse('1.2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(1.2, epsilon);
      check(evaluator).parse('34').isSuccess
        ..isAtEnd
        ..value.isCloseTo(34, epsilon);
      check(evaluator).parse('34.7').isSuccess
        ..isAtEnd
        ..value.isCloseTo(34.7, epsilon);
      check(evaluator).parse('56.78').isSuccess
        ..isAtEnd
        ..value.isCloseTo(56.78, epsilon);
    });
    test('error', () {
      check(evaluator).parse('').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('-').isFailure
        ..position.equals(1)
        ..message.equals('number expected');
      check(evaluator).parse('(').isFailure
        ..isAtStart
        ..message.equals('number expected');
      check(evaluator).parse('0.').isFailure
        ..position.equals(1)
        ..message.equals('end of input expected');
    });
  });
  group('priority', () {
    test('parser', () {
      check(parser).parse('2 * 3 + 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['2', '*', '3'],
          '+',
          '4',
        ]);
      check(parser).parse('2 + 3 * 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '+',
          ['3', '*', '4'],
        ]);
      check(parser).parse('-2 ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['2', '^', '2'],
        ]);
      check(parser).parse('(-2) ^ 2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            '(',
            ['-', '2'],
            ')',
          ],
          '^',
          '2',
        ]);
      check(parser).parse('2 ^ -3 * 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          [
            '2',
            '^',
            ['-', '3'],
          ],
          '*',
          '4',
        ]);
      check(parser).parse('2 ^ -3++').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            '-',
            ['3', '++'],
          ],
        ]);
      check(parser).parse('2 ^ 3 ^ -4 ^ 5 ^ -6').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            '3',
            '^',
            [
              '-',
              [
                '4',
                '^',
                [
                  '5',
                  '^',
                  ['-', '6'],
                ],
              ],
            ],
          ],
        ]);
    });
    test('evaluator', () {
      check(evaluator).parse('2 * 3 + 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(10, epsilon);
      check(evaluator).parse('2 + 3 * 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(14, epsilon);
      check(evaluator).parse('6 / 3 + 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(6, epsilon);
      check(evaluator).parse('2 + 6 / 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(5, epsilon);
      check(evaluator).parse('-2 ^ 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-4, epsilon);
      check(evaluator).parse('(-2) ^ 2').isSuccess
        ..isAtEnd
        ..value.isCloseTo(4, epsilon);
      check(evaluator).parse('2 ^ -3 * 4').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0.5, epsilon);
      check(evaluator).parse('2 ^ -3++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(0.0625, epsilon);
      check(evaluator).parse('-2++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-3, epsilon);
      check(evaluator).parse('(-2)++').isSuccess
        ..isAtEnd
        ..value.isCloseTo(-1, epsilon);
    });
    test('multiple prefix precedence levels', () {
      final builder = ExpressionBuilder<Object>();
      builder.primitive(digit().trim());
      builder.wrapper(char('(').trim(), char(')').trim(), (_, v, _) => v);
      builder.group().prefix(char('~').trim(), (op, a) => [op, a]);
      builder.group().right(char('^').trim(), (a, op, b) => [a, op, b]);
      builder.group().prefix(char('-').trim(), (op, a) => [op, a]);
      final multi = builder.build().end();

      check(linter(multi)).isEmpty;
      check(multi).parse('~2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          ['~', '2'],
          '^',
          '3',
        ]);
      check(multi).parse('-2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['2', '^', '3'],
        ]);
      check(multi).parse('2 ^ ~3 ^ 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            ['~', '3'],
            '^',
            '4',
          ],
        ]);
      check(multi).parse('2 ^ -3 ^ 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            '-',
            ['3', '^', '4'],
          ],
        ]);
      check(multi).parse('-~2').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['~', '2'],
        ]);
      check(multi).parse('~-2 ^ 3').isFailure.position.equals(1);
      check(multi).parse('~(-2 ^ 3)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '~',
          [
            '-',
            ['2', '^', '3'],
          ],
        ]);
    });
    test('same-group multiple prefixes below right', () {
      final builder = ExpressionBuilder<Object>();
      builder.primitive(digit().trim());
      builder.group().right(char('^').trim(), (a, op, b) => [a, op, b]);
      builder.group()
        ..prefix(char('~').trim(), (op, a) => [op, a])
        ..prefix(char('-').trim(), (op, a) => [op, a]);
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(parser).parse('~-2 ^ 3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '~',
          [
            '-',
            ['2', '^', '3'],
          ],
        ]);
      check(parser).parse('2 ^ ~-3 ^ 4').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          [
            '~',
            [
              '-',
              ['3', '^', '4'],
            ],
          ],
        ]);
    });
    test('left-associative infix above prefix', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.group().left(char('*'), (a, op, b) => '($a$op$b)');
      builder.group().prefix(char('-'), (op, a) => '($op$a)');
      builder.group().left(char('+'), (a, op, b) => '($a$op$b)');
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(parser).parse('-2*3').isSuccess
        ..isAtEnd
        ..value.equals('(-(2*3))');
      check(parser).parse('2*-3').isSuccess
        ..isAtEnd
        ..value.equals('(2*(-3))');
      check(parser).parse('2*3*-4').isSuccess
        ..isAtEnd
        ..value.equals('((2*3)*(-4))');
      check(parser).parse('2*-3*4').isSuccess
        ..isAtEnd
        ..value.equals('(2*(-(3*4)))');
      check(parser).parse('1+2*-3*4+5').isSuccess
        ..isAtEnd
        ..value.equals('((1+(2*(-(3*4))))+5)');
      check(parser).parse('2*-').isFailure.position.equals(1);
    });
    test('interleaved infix and prefix tiers share placeholders cleanly', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.group().right(char('^'), (a, op, b) => '($a$op$b)');
      builder.group().left(char('*'), (a, op, b) => '($a$op$b)');
      builder.group().prefix(char('-'), (op, a) => '($op$a)');
      builder.group().right(char('='), (a, op, b) => '($a$op$b)');
      builder.group().prefix(char('~'), (op, a) => '($op$a)');
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(
        linter(
          parser,
          excludedTypes: const {},
        ).where((issue) => issue.title == 'Nested choice'),
      ).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parse('2^-3*4').isSuccess
        ..isAtEnd
        ..value.equals('(2^(-(3*4)))');
      check(parser).parse('2*~3=4').isSuccess
        ..isAtEnd
        ..value.equals('(2*(~(3=4)))');
      check(parser).parse('2^-3=~4').isSuccess
        ..isAtEnd
        ..value.equals('((2^(-3))=(~4))');
      check(parser).parse('2^~-3^4').isSuccess
        ..isAtEnd
        ..value.equals('(2^(~(-(3^4))))');
      check(parser).parse('-2^~3=4').isSuccess
        ..isAtEnd
        ..value.equals('(-(2^(~(3=4))))');
    });
    test('same-group right and left above prefix', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.group()
        ..right(char('^'), (a, op, b) => '($a$op$b)')
        ..left(char('*'), (a, op, b) => '($a$op$b)');
      builder.group().prefix(char('-'), (op, a) => '($op$a)');
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parse('2*3^-4').isSuccess
        ..isAtEnd
        ..value.equals('(2*(3^(-4)))');
      check(parser).parse('2^-3*4').isSuccess
        ..isAtEnd
        ..value.equals('(2^(-(3*4)))');
      check(parser).parse('2*-3^4').isSuccess
        ..isAtEnd
        ..value.equals('(2*(-(3^4)))');
    });
    test('same-group multiple prefixes with postfix, right, and left', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(letter());
      builder.group()
        ..prefix(char('!'), (op, v) => '$op($v)')
        ..prefix(char('~'), (op, v) => '$op($v)')
        ..postfix(char('?'), (v, op) => '($v)$op')
        ..right(char('^'), (a, op, b) => '($a$op$b)')
        ..left(char('+'), (a, op, b) => '($a$op$b)');
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(parser).parse('!~a?').isSuccess
        ..isAtEnd
        ..value.equals('(!(~(a)))?');
      check(parser).parse('~!a^!b').isSuccess
        ..isAtEnd
        ..value.equals('(~(!(a))^!(b))');
      check(parser).parse('a+!~b^~c?').isSuccess
        ..isAtEnd
        ..value.equals('(a+(!(~(b))^(~(c))?))');
    });
    group('stratification with intermediate tiers', () {
      test('postfix > postfix > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(letter());
        builder.group().postfix(char('!'), (v, op) => '($v$op)');
        builder.group().postfix(char('?'), (v, op) => '($v$op)');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(linter(parser)).isEmpty;
        check(parser).parse('-a!?').isSuccess
          ..isAtEnd
          ..value.equals('(-((a!)?))');
        check(parser).parse('a?!').isFailure.position.equals(2);
        check(parser).parse('-a?!').isFailure.position.equals(3);
      });
      test('right > postfix > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().right(char('^'), (a, op, b) => '($a$op$b)');
        builder.group().postfix(char('!'), (v, op) => '($v$op)');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(linter(parser)).isEmpty;
        check(parser).parse('2!^3').isFailure.position.equals(2);
        check(parser).parse('-2!^3').isFailure.position.equals(3);
        check(parser).parse('2^-3!').isSuccess
          ..isAtEnd
          ..value.equals('(2^(-(3!)))');
        check(parser).parse('2^-3!^4').isFailure.position.equals(5);
      });
      test('left > postfix > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().left(char('*'), (a, op, b) => '($a$op$b)');
        builder.group().postfix(char('!'), (v, op) => '($v$op)');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(linter(parser)).isEmpty;
        check(parser).parse('2!*3').isFailure.position.equals(2);
        check(parser).parse('-2!*3').isFailure.position.equals(3);
        check(parser).parse('2*-3!').isSuccess
          ..isAtEnd
          ..value.equals('(2*(-(3!)))');
        check(parser).parse('2*-3!*4').isFailure.position.equals(5);
      });
      test('right > optional > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().right(char('^'), (a, op, b) => '($a$op$b)');
        builder.group().optional('0');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(parser).parse('^2').isFailure.isAtStart;
        check(parser).parse('-^2').isFailure.position.equals(1);
        check(parser).parse('-').isSuccess
          ..isAtEnd
          ..value.equals('(-0)');
        check(parser).parse('2^-').isSuccess
          ..isAtEnd
          ..value.equals('(2^(-0))');
      });
    });
    group('backward compatibility', () {
      test('overlapping prefixes across groups preserve outer precedence', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().prefix(char('-'), (_, v) => 'neg($v)');
        builder.group().prefix(string('--'), (_, v) => 'dec($v)');
        final parser = builder.build().end();

        check(parser).parse('-1').isSuccess
          ..isAtEnd
          ..value.equals('neg(1)');
        check(parser).parse('--1').isSuccess
          ..isAtEnd
          ..value.equals('dec(1)');
        check(parser).parse('---1').isSuccess
          ..isAtEnd
          ..value.equals('dec(neg(1))');
      });
      test('signed number literal workaround preserves AST and value', () {
        final builder = ExpressionBuilder<String>();
        builder
          ..primitive(
            seq2(char('-').optional(), digit()).flatten().map((s) => 'Num($s)'),
          )
          ..primitive(char('x').map((s) => 'Var($s)'));
        builder.group().right(char('^'), (l, _, r) => 'Pow($l,$r)');
        builder.group().prefix(char('-'), (_, v) => 'Neg($v)');
        final parser = builder.build().end();

        check(parser).parse('-2').isSuccess
          ..isAtEnd
          ..value.equals('Neg(Num(2))');
        check(parser).parse('-2^3').isSuccess
          ..isAtEnd
          ..value.equals('Neg(Pow(Num(2),Num(3)))');
        check(parser).parse('2^-3').isSuccess
          ..isAtEnd
          ..value.equals('Pow(Num(2),Num(-3))');
        check(parser).parse('2^-3^2').isSuccess
          ..isAtEnd
          ..value.equals('Pow(Num(2),Pow(Num(-3),Num(2)))');
        check(parser).parse('2^-x^2').isSuccess
          ..isAtEnd
          ..value.equals('Pow(Num(2),Neg(Pow(Var(x),Num(2))))');
      });
      test('negation baked into exponent separator workaround', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().right(
          seq2(char('^'), char('-').star()),
          (l, op, r) => 'Pow($l,${op.$2.fold(r, (v, _) => 'Neg($v)')})',
        );
        builder.group().prefix(char('-'), (_, v) => 'Neg($v)');
        final parser = builder.build().end();

        check(parser).parse('-2^3').isSuccess
          ..isAtEnd
          ..value.equals('Neg(Pow(2,3))');
        check(parser).parse('2^-3').isSuccess
          ..isAtEnd
          ..value.equals('Pow(2,Neg(3))');
        check(parser).parse('2^--3').isSuccess
          ..isAtEnd
          ..value.equals('Pow(2,Neg(Neg(3)))');
        check(parser).parse('2^-3^2').isSuccess
          ..isAtEnd
          ..value.equals('Pow(2,Neg(Pow(3,2)))');
      });
      test('failure positions with trimmed or multi-token prefixes', () {
        final trimmed = ExpressionBuilder<String>()
          ..primitive(digit())
          ..group().prefix(char('-').trim(), (_, v) => '(-$v)');
        check(trimmed.build().end()).parse('   x').isFailure
          ..isAtStart
          ..message.equals('digit expected');

        final multiToken = ExpressionBuilder<String>()
          ..primitive(digit())
          ..group().prefix(seq2(char('-'), char('>')), (_, v) => '(->$v)');
        check(multiToken.build().end()).parse('-1').isFailure
          ..isAtStart
          ..message.equals('digit expected');
      });
      test('deprecated group.wrapper delegates to builder.wrapper', () {
        final multi = ExpressionBuilder<String>();
        multi.primitive(digit());
        // ignore: deprecated_member_use_from_same_package
        multi.group().wrapper(char('['), char(']'), (_, v, _) => 'single($v)');
        multi.group()
        // ignore: deprecated_member_use_from_same_package
        .wrapper(string('[['), string(']]'), (_, v, _) => 'double($v)');
        final multiParser = multi.build().end();
        check(multiParser).parse('[1]').isSuccess
          ..isAtEnd
          ..value.equals('single(1)');
        check(multiParser).parse('[[1]]').isSuccess
          ..isAtEnd
          ..value.equals('single(single(1))');

        final withLowerPrefix = ExpressionBuilder<String>();
        withLowerPrefix.primitive(digit());
        withLowerPrefix.wrapper(char('<'), char('>'), (_, v, _) => '<$v>');
        withLowerPrefix.group().right(char('^'), (l, _, r) => '($l^$r)');
        withLowerPrefix.group()
          // ignore: deprecated_member_use_from_same_package
          ..wrapper(char('('), char(')'), (_, v, _) => '[$v]')
          ..prefix(char('-'), (_, v) => '(-$v)');
        final parser = withLowerPrefix.build().end();
        check(
          linter(
            parser,
            excludedTypes: const {},
          ).where((issue) => issue.title == 'Nested choice'),
        ).isEmpty;
        check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
            .isEmpty;
        check(parser).parse('2^-(3)').isSuccess
          ..isAtEnd
          ..value.equals('(2^(-[3]))');
        check(parser).parse('(1)^2').isSuccess
          ..isAtEnd
          ..value.equals('([1]^2)');
        check(parser).parse('<1>^2').isSuccess
          ..isAtEnd
          ..value.equals('(<1>^2)');
      });
    });
  });
  group('builder', () {
    test('empty', () {
      // ignore: petitparser_tools/expression_builder_misuse
      final builder = ExpressionBuilder<String>();
      check(
        builder.build,
      ).throwsAssertionError(message: 'At least one primitive parser expected');
    }, skip: !hasAssertionsEnabled());
    test('no primitive', () {
      // ignore: petitparser_tools/expression_builder_misuse
      final builder = ExpressionBuilder<String>();
      builder.wrapper(char('('), char(')'), (l, v, r) => '[$v]');
      check(
        builder.build,
      ).throwsAssertionError(message: 'At least one primitive parser expected');
    }, skip: !hasAssertionsEnabled());
    test('primitive only and empty group', () {
      final primOnly = ExpressionBuilder<String>()..primitive(digit());
      final p1 = primOnly.build().end();
      check(Analyzer(p1).parsers.whereType<SettableParser<Object?>>()).isEmpty;
      check(p1).parse('5').isSuccess
        ..isAtEnd
        ..value.equals('5');

      final emptyGroup = ExpressionBuilder<String>()..primitive(digit());
      // ignore: petitparser_tools/expression_builder_misuse
      final _ = emptyGroup.group();
      final p2 = emptyGroup.build().end();
      check(Analyzer(p2).parsers.whereType<SettableParser<Object?>>()).isEmpty;
      check(p2).parse('5').isSuccess
        ..isAtEnd
        ..value.equals('5');
    });
    test('wrapper only', () {
      final builder = ExpressionBuilder<String>()
        ..primitive(digit())
        ..wrapper(char('('), char(')'), (_, v, _) => '[$v]');
      final parser = builder.build().end();
      check(linter(parser)).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(parser).parse('((1))').isSuccess
        ..isAtEnd
        ..value.equals('[[1]]');
    });
    test('loopback', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(seq2(char('a'), builder.loopback).flatten());
      builder.primitive(char('b'));
      final parser = builder.build();
      check(parser).parse('b').isSuccess
        ..isAtEnd
        ..value.equals('b');
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.equals('ab');
      check(parser).parse('aab').isSuccess
        ..isAtEnd
        ..value.equals('aab');
    });
    test('loopback in operators across repeated build calls', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.primitive(
        seq2(char('@'), builder.loopback).map2((_, v) => '@($v)'),
      );
      builder.wrapper(char('('), char(')'), (_, v, _) => '($v)');
      builder.group().postfix(
        seq3(char('['), builder.loopback, char(']')),
        (a, op) => '$a[${op.$2}]',
      );
      builder.group().right(char('^'), (l, _, r) => '($l^$r)');
      builder.group().prefix(char('-'), (_, v) => '(-$v)');
      final first = builder.build().end();

      builder.group().left(char('+'), (l, _, r) => '($l+$r)');
      final second = builder.build().end();

      check(linter(first)).isEmpty;
      check(linter(second)).isEmpty;
      check(Analyzer(first).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(Analyzer(second).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(first).parse('2^-@1[0]').isSuccess
        ..isAtEnd
        ..value.equals('(2^(-@(1[0])))');
      check(first).parse('1+2').isFailure.position.equals(1);
      check(second).parse('1+2^-@1[0+1]').isSuccess
        ..isAtEnd
        ..value.equals('(1+(2^(-@(1[(0+1)]))))');
    });
    test('loopback primitive built repeatedly does not retain placeholder', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(builder.loopback);
      final first = builder.build();
      check(first).isA<SettableParser<String>>();

      builder.primitive(digit());
      builder.group().left(char('+'), (l, _, r) => '($l+$r)');
      final second = builder.build().end();
      check(Analyzer(second).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
    });
    test('repeated build calls remain independent', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.wrapper(char('('), char(')'), (_, v, _) => '($v)');
      builder.group().left(char('+'), (l, _, r) => '[$l+$r]');
      final first = builder.build().end();

      builder.group().left(char('-'), (l, _, r) => '[$l-$r]');
      final second = builder.build().end();

      check(first).parse('1+2').isSuccess
        ..isAtEnd
        ..value.equals('[1+2]');
      check(first).parse('(1+2)').isSuccess
        ..isAtEnd
        ..value.equals('([1+2])');
      check(first).parse('1-2').isFailure.position.equals(1);
      check(second).parse('(1+2)-3').isSuccess
        ..isAtEnd
        ..value.equals('[([1+2])-3]');
      check(first).parse('(1+2)').isSuccess
        ..isAtEnd
        ..value.equals('([1+2])');
    });
    test('repeated build calls with prefix and right remain independent', () {
      final builder = ExpressionBuilder<Object>();
      builder.primitive(digit());
      builder.group().right(char('^'), (a, op, b) => [a, op, b]);
      builder.group().prefix(char('-'), (op, a) => [op, a]);
      final first = builder.build().end();

      builder.group().left(char('+'), (a, op, b) => [a, op, b]);
      final second = builder.build().end();

      check(Analyzer(first).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(Analyzer(second).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(first).parse('2^-3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '2',
          '^',
          ['-', '3'],
        ]);
      check(first).parse('1+2').isFailure.position.equals(1);
      check(second).parse('1+2^-3').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '1',
          '+',
          [
            '2',
            '^',
            ['-', '3'],
          ],
        ]);
    });
    test('prefix-only builder with wrapper has no SettableParser', () {
      final builder = ExpressionBuilder<Object>();
      builder.primitive(digit());
      builder.wrapper(char('('), char(')'), (_, v, _) => ['(', v, ')']);
      builder.group().prefix(char('-'), (op, a) => [op, a]);
      final prefixOnly = builder.build().end();

      check(linter(prefixOnly)).isEmpty;
      check(Analyzer(prefixOnly).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(prefixOnly).parse('1').isSuccess
        ..isAtEnd
        ..value.equals('1');
      check(prefixOnly).parse('-1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals(['-', '1']);
      check(prefixOnly).parse('--1').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          ['-', '1'],
        ]);
      check(prefixOnly).parse('-(-1)').isSuccess
        ..isAtEnd
        ..value.isA<Iterable<Object?>>().deepEquals([
          '-',
          [
            '(',
            ['-', '1'],
            ')',
          ],
        ]);
      check(prefixOnly).parse('-').isFailure
        ..position.equals(1)
        ..message.equals('digit expected');
    });
    group('epsilon', () {
      test('primitive', () {
        final builder = ExpressionBuilder<String>();
        builder
          ..primitive(noneOf('()'))
          ..primitive(epsilonWith('*'))
          ..wrapper(char('('), char(')'), (_, v, _) => '[$v]');
        final parser = builder.build().end();
        check(parser).parse('').isSuccess
          ..isAtEnd
          ..value.equals('*');
        check(parser).parse('a').isSuccess
          ..isAtEnd
          ..value.equals('a');
        check(parser).parse('(a)').isSuccess
          ..isAtEnd
          ..value.equals('[a]');
        check(parser).parse('((a))').isSuccess
          ..isAtEnd
          ..value.equals('[[a]]');
        check(parser).parse('()').isSuccess
          ..isAtEnd
          ..value.equals('[*]');
        check(parser).parse('(())').isSuccess
          ..isAtEnd
          ..value.equals('[[*]]');
      });
      test('left', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(any());
        builder.group().left(epsilonWith(null), (a, _, b) => '[$a$b]');
        final parser = builder.build().end();
        check(parser).parse('').isFailure.isAtStart;
        check(parser).parse('a').isSuccess
          ..isAtEnd
          ..value.equals('a');
        check(parser).parse('ab').isSuccess
          ..isAtEnd
          ..value.equals('[ab]');
        check(parser).parse('abc').isSuccess
          ..isAtEnd
          ..value.equals('[[ab]c]');
        check(parser).parse('abcd').isSuccess
          ..isAtEnd
          ..value.equals('[[[ab]c]d]');
      });
      test('right', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(any());
        builder.group().right(epsilonWith(null), (a, _, b) => '[$a$b]');
        final parser = builder.build().end();
        check(parser).parse('').isFailure.isAtStart;
        check(parser).parse('a').isSuccess
          ..isAtEnd
          ..value.equals('a');
        check(parser).parse('ab').isSuccess
          ..isAtEnd
          ..value.equals('[ab]');
        check(parser).parse('abc').isSuccess
          ..isAtEnd
          ..value.equals('[a[bc]]');
        check(parser).parse('abcd').isSuccess
          ..isAtEnd
          ..value.equals('[a[b[cd]]]');
      });
    });
    group('optional', () {
      test('basic', () {
        final builder = ExpressionBuilder<String>();
        builder
          ..primitive(digit())
          ..wrapper(char('('), char(')'), (_, v, _) => '($v)')
          ..group().optional('∅');
        final parser = builder.build().end();
        check(parser).parse('').isSuccess
          ..isAtEnd
          ..value.equals('∅');
        check(parser).parse('()').isSuccess
          ..isAtEnd
          ..value.equals('(∅)');
        check(parser).parse('1').isSuccess
          ..isAtEnd
          ..value.equals('1');
        check(parser).parse('(1)').isSuccess
          ..isAtEnd
          ..value.equals('(1)');
      });
      test('before prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().optional('∅');
        builder.group().prefix(char('-'), (_, v) => '(-$v)');
        final parser = builder.build().end();
        check(parser).parse('').isSuccess
          ..isAtEnd
          ..value.equals('∅');
        check(parser).parse('1').isSuccess
          ..isAtEnd
          ..value.equals('1');
        check(parser).parse('-').isSuccess
          ..isAtEnd
          ..value.equals('(-∅)');
        check(parser).parse('--').isSuccess
          ..isAtEnd
          ..value.equals('(-(-∅))');
        check(parser).parse('-1').isSuccess
          ..isAtEnd
          ..value.equals('(-1)');
      });
      test('with prefix before left', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group()
          ..prefix(char('-'), (_, v) => '(-$v)')
          ..optional('∅');
        builder.group().left(char('+'), (l, _, r) => '($l+$r)');
        final parser = builder.build().end();
        check(parser).parse('').isSuccess
          ..isAtEnd
          ..value.equals('∅');
        check(parser).parse('1').isSuccess
          ..isAtEnd
          ..value.equals('1');
        check(parser).parse('-').isFailure.isAtStart;
        check(parser).parse('-1').isSuccess
          ..isAtEnd
          ..value.equals('(-1)');
        check(parser).parse('+').isSuccess
          ..isAtEnd
          ..value.equals('(∅+∅)');
        check(parser).parse('1+-2').isSuccess
          ..isAtEnd
          ..value.equals('(1+(-2))');
      });
      test('repeated', () {
        // ignore: petitparser_tools/expression_builder_misuse
        final builder = ExpressionBuilder<String>();
        final group = builder.group();
        group.optional('foo');
        check(
          () => group.optional('bar'),
        ).throwsAssertionError(message: 'At most one optional value expected');
      }, skip: !hasAssertionsEnabled());
    });
  });
  group('examples', () {
    test('regex', () {
      final builder = ExpressionBuilder<String>();
      builder
        ..primitive(noneOf(')'))
        ..wrapper(char('('), char(')'), (_, value, _) => '($value)');
      builder.group()
        ..prefix(char('!'), (_, value) => '!($value)')
        ..postfix(char('?'), (value, _) => '($value)?')
        ..left(char('|'), (left, _, right) => '($left|$right)')
        ..right(char('&'), (left, _, right) => '($left&$right)');
      builder.group()
        ..left(epsilonWith(null), (a, _, b) => '[$a$b]')
        ..optional('∅');
      final parser = builder.build().end();
      check(parser).parse('').isSuccess
        ..isAtEnd
        ..value.equals('∅');
      check(parser).parse('a').isSuccess
        ..isAtEnd
        ..value.equals('a');
      check(parser).parse('ab').isSuccess
        ..isAtEnd
        ..value.equals('[ab]');
      check(parser).parse('abc').isSuccess
        ..isAtEnd
        ..value.equals('[[ab]c]');
      check(parser).parse('a&b').isSuccess
        ..isAtEnd
        ..value.equals('(a&b)');
      check(parser).parse('a&b&c').isSuccess
        ..isAtEnd
        ..value.equals('(a&(b&c))');
      check(parser).parse('a|b').isSuccess
        ..isAtEnd
        ..value.equals('(a|b)');
      check(parser).parse('a|b|c').isSuccess
        ..isAtEnd
        ..value.equals('((a|b)|c)');
      check(parser).parse('a?').isSuccess
        ..isAtEnd
        ..value.equals('(a)?');
      check(parser).parse('a??').isSuccess
        ..isAtEnd
        ..value.equals('((a)?)?');
      check(parser).parse('!a').isSuccess
        ..isAtEnd
        ..value.equals('!(a)');
      check(parser).parse('!!a').isSuccess
        ..isAtEnd
        ..value.equals('!(!(a))');
      check(parser).parse('!a?').isSuccess
        ..isAtEnd
        ..value.equals('(!(a))?');
      check(parser).parse('!a|b').isSuccess
        ..isAtEnd
        ..value.equals('(!(a)|b)');
      check(parser).parse('a&!b').isSuccess
        ..isAtEnd
        ..value.equals('(a&!(b))');
      check(parser).parse('!').isFailure.isAtStart;
      check(parser).parse('!!').isFailure.isAtStart;
      check(parser).parse('(!)').isFailure.position.equals(1);
      check(parser).parse('a!').isFailure.position.equals(1);
      check(parser).parse('a|!').isFailure.position.equals(2);
      check(parser).parse('()').isSuccess
        ..isAtEnd
        ..value.equals('(∅)');
      check(parser).parse('(a)').isSuccess
        ..isAtEnd
        ..value.equals('(a)');
      check(parser).parse('(ab)').isSuccess
        ..isAtEnd
        ..value.equals('([ab])');
      check(parser).parse('(abc)').isSuccess
        ..isAtEnd
        ..value.equals('([[ab]c])');
    });
    test('indexing', () {
      final builder = ExpressionBuilder<String>();
      builder
        ..primitive(word().plusString().trim())
        ..primitive(
          builder.loopback
              .starSeparated(char(',').trim())
              .skip(before: char('[').trim(), after: char(']').trim())
              .map((list) => '[${list.elements.join(', ')}]'),
        )
        ..wrapper(
          char('(').trim(),
          char(')').trim(),
          (_, value, _) => '($value)',
        );
      builder.group()
        ..postfix(
          builder.loopback.skip(
            before: char('[').trim(),
            after: char(']').trim(),
          ),
          (target, index) => 'index($target, $index)',
        )
        ..postfix(
          builder.loopback
              .starSeparated(char(',').trim())
              .skip(before: char('(').trim(), after: char(')').trim()),
          (target, args) => 'call($target, [${args.elements.join(', ')}])',
        );
      builder.group().prefix(char('-').trim(), (_, value) => '(-$value)');
      builder.group().left(
        char('+').trim(),
        (left, _, right) => '($left + $right)',
      );
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parse('a[0]').isSuccess
        ..isAtEnd
        ..value.equals('index(a, 0)');
      check(parser).parse('a[0][1]').isSuccess
        ..isAtEnd
        ..value.equals('index(index(a, 0), 1)');
      check(parser).parse('[1, 2, 3][0]').isSuccess
        ..isAtEnd
        ..value.equals('index([1, 2, 3], 0)');
      check(parser).parse('[[1, 2], 1][0][0]').isSuccess
        ..isAtEnd
        ..value.equals('index(index([[1, 2], 1], 0), 0)');
      check(parser).parse('f()[3]').isSuccess
        ..isAtEnd
        ..value.equals('index(call(f, []), 3)');
      check(parser).parse('f(1, 2)[0](3)').isSuccess
        ..isAtEnd
        ..value.equals('call(index(call(f, [1, 2]), 0), [3])');
      check(parser).parse('a[1 + 2]').isSuccess
        ..isAtEnd
        ..value.equals('index(a, (1 + 2))');
      check(parser).parse('-a[0]').isSuccess
        ..isAtEnd
        ..value.equals('(-index(a, 0))');
      check(parser).parse('[]').isSuccess
        ..isAtEnd
        ..value.equals('[]');
      check(parser).parse('a[').isFailure.position.equals(1);
      check(parser).parse('a[]').isFailure.position.equals(1);
    });
    test('indexing assignment', () {
      final builder = ExpressionBuilder<String>();
      builder
        ..primitive(word().plusString().trim())
        ..primitive(
          builder.loopback
              .starSeparated(char(',').trim())
              .skip(before: char('[').trim(), after: char(']').trim())
              .map((list) => '[${list.elements.join(', ')}]'),
        )
        ..wrapper(
          char('(').trim(),
          char(')').trim(),
          (_, value, _) => '($value)',
        );
      builder.group()
        ..postfix(
          builder.loopback.skip(
            before: char('[').trim(),
            after: char(']').trim(),
          ),
          (target, index) => 'index($target, $index)',
        )
        ..postfix(
          builder.loopback
              .starSeparated(char(',').trim())
              .skip(before: char('(').trim(), after: char(')').trim()),
          (target, args) => 'call($target, [${args.elements.join(', ')}])',
        );
      builder.group().left(
        char('+').trim(),
        (left, _, right) => '($left + $right)',
      );
      final expression = builder.build();
      bool isAssignable(String expr) =>
          !expr.startsWith('(') &&
          !expr.startsWith('call(') &&
          !expr.startsWith('[');
      final assignment = seq2(
        expression.where(isAssignable, message: 'assignable target expected'),
        expression.skip(before: char('=').trim()),
      ).map2((target, value) => 'assign($target, $value)');
      final statement = [assignment, expression].toChoiceParser().end();

      check(statement).parse('a = 1').isSuccess
        ..isAtEnd
        ..value.equals('assign(a, 1)');
      check(statement).parse('a[0] = 1').isSuccess
        ..isAtEnd
        ..value.equals('assign(index(a, 0), 1)');
      check(statement).parse('f()[3] = 1').isSuccess
        ..isAtEnd
        ..value.equals('assign(index(call(f, []), 3), 1)');
      check(statement).parse('[a, b, c][1][0] = 3').isSuccess
        ..isAtEnd
        ..value.equals('assign(index(index([a, b, c], 1), 0), 3)');
      check(statement).parse('a + 2 = 1').isFailure
        ..position.equals(6)
        ..message.equals('end of input expected');
      check(statement).parse('f() = 1').isFailure
        ..position.equals(4)
        ..message.equals('end of input expected');
      check(statement).parse('[1, 2] = 1').isFailure
        ..position.equals(7)
        ..message.equals('end of input expected');
    });
    test('ternary', () {
      final builder = ExpressionBuilder<String>();
      builder
        ..primitive(word().plusString().trim())
        ..wrapper(
          char('(').trim(),
          char(')').trim(),
          (_, value, _) => '($value)',
        );
      builder.group().left(
        char('+').trim(),
        (left, _, right) => '($left + $right)',
      );
      builder.group().right(
        builder.loopback.skip(
          before: char('?').trim(),
          after: char(':').trim(),
        ),
        (condition, thenExpr, elseExpr) =>
            '($condition ? $thenExpr : $elseExpr)',
      );
      builder.group().left(
        char(',').trim(),
        (left, _, right) => '($left, $right)',
      );
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parse('a ? b : c').isSuccess
        ..isAtEnd
        ..value.equals('(a ? b : c)');
      check(parser).parse('a ? b : c ? d : e').isSuccess
        ..isAtEnd
        ..value.equals('(a ? b : (c ? d : e))');
      check(parser).parse('a ? b ? c : d : e').isSuccess
        ..isAtEnd
        ..value.equals('(a ? (b ? c : d) : e)');
      check(parser).parse('a + b ? c + d : e + f').isSuccess
        ..isAtEnd
        ..value.equals('((a + b) ? (c + d) : (e + f))');
      check(parser).parse('a ? b : c, d').isSuccess
        ..isAtEnd
        ..value.equals('((a ? b : c), d)');
      check(parser).parse('a ? b, c : d').isSuccess
        ..isAtEnd
        ..value.equals('(a ? (b, c) : d)');
      check(parser).parse('a ? b').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
      check(parser).parse('a ? b :').isFailure
        ..position.equals(2)
        ..message.equals('end of input expected');
    });
    test('ternary with assignment and left-associative', () {
      final rightBuilder = ExpressionBuilder<String>();
      rightBuilder.primitive(word().plusString().trim());
      rightBuilder.group()
        ..right(
          rightBuilder.loopback.skip(
            before: char('?').trim(),
            after: char(':').trim(),
          ),
          (condition, thenExpr, elseExpr) =>
              '($condition ? $thenExpr : $elseExpr)',
        )
        ..right(char('=').trim(), (left, _, right) => '($left = $right)');
      final rightParser = rightBuilder.build().end();

      check(linter(rightParser)).isEmpty;
      check(Analyzer(rightParser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(rightParser).parse('x = a ? b : c').isSuccess
        ..isAtEnd
        ..value.equals('(x = (a ? b : c))');
      check(rightParser).parse('a ? b : x = c').isSuccess
        ..isAtEnd
        ..value.equals('(a ? b : (x = c))');
      check(rightParser).parse('x = a ? b : y = c').isSuccess
        ..isAtEnd
        ..value.equals('(x = (a ? b : (y = c)))');

      final leftBuilder = ExpressionBuilder<String>();
      leftBuilder.primitive(word().plusString().trim());
      leftBuilder.group().left(
        leftBuilder.loopback.skip(
          before: char('?').trim(),
          after: char(':').trim(),
        ),
        (condition, thenExpr, elseExpr) =>
            '($condition ? $thenExpr : $elseExpr)',
      );
      final leftParser = leftBuilder.build().end();

      check(linter(leftParser)).isEmpty;
      check(Analyzer(leftParser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(leftParser).parse('a ? b : c ? d : e').isSuccess
        ..isAtEnd
        ..value.equals('((a ? b : c) ? d : e)');
      check(leftParser).parse('a ? b ? c : d : e').isSuccess
        ..isAtEnd
        ..value.equals('(a ? (b ? c : d) : e)');
    });
  });
  test('linter', () {
    check(linter(parser)).isEmpty;
    check(linter(evaluator)).isEmpty;
    check(
      linter(
        parser,
        excludedTypes: const {},
      ).where((issue) => issue.title == 'Nested choice'),
    ).isEmpty;
    check(
      linter(
        evaluator,
        excludedTypes: const {},
      ).where((issue) => issue.title == 'Nested choice'),
    ).isEmpty;
    check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
        .isEmpty;
    check(Analyzer(evaluator).parsers.whereType<SettableParser<Object?>>())
        .isEmpty;
  });
  test('accept parity on failing inputs', () {
    for (final input in ['', '-', '--', '(', '(1', 'sqrt(', '2 ^ -', '1 + -']) {
      check(evaluator.accept(input)).isFalse;
    }
    for (final input in ['1', '-1', '2 ^ -3', '2 ^ -2 ^ 3', '2 ^ -3++']) {
      check(evaluator.accept(input)).isTrue;
    }
  });
}
