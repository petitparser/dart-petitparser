import 'dart:math' as math;

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/reflection.dart';
import 'package:test/scaffolding.dart';

import 'utils/checks.dart';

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
      check(parser).parseSuccess('1 + 2', result: ['1', '+', '2']);
      check(parser).parseSuccess(
        '1 + 2 + 3',
        result: [
          ['1', '+', '2'],
          '+',
          '3',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('1 + 2', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('2 + 1', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('1 + 2.3', result: closeTo(3.3, epsilon));
      check(evaluator).parseSuccess('2.3 + 1', result: closeTo(3.3, epsilon));
      check(evaluator).parseSuccess('1 + -2', result: closeTo(-1, epsilon));
      check(evaluator).parseSuccess('-2 + 1', result: closeTo(-1, epsilon));
    });
    test('evaluator many', () {
      check(evaluator).parseSuccess('1', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('1 + 2', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('1 + 2 + 3', result: closeTo(6, epsilon));
      check(evaluator)
          .parseSuccess('1 + 2 + 3 + 4', result: closeTo(10, epsilon));
      check(evaluator)
          .parseSuccess('1 + 2 + 3 + 4 + 5', result: closeTo(15, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('1 +', message: 'end of input expected', position: 2);
      check(
        evaluator,
      ).parseFailure('1 + 2 +', message: 'end of input expected', position: 6);
    });
  });
  group('sub', () {
    test('parser', () {
      check(parser).parseSuccess('1 - 2', result: ['1', '-', '2']);
      check(parser).parseSuccess(
        '1 - 2 - 3',
        result: [
          ['1', '-', '2'],
          '-',
          '3',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('1 - 2', result: closeTo(-1, epsilon));
      check(evaluator).parseSuccess('1.2 - 1.2', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('1 - -2', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('-1 - -2', result: closeTo(1, epsilon));
    });
    test('evaluator many', () {
      check(evaluator).parseSuccess('1', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('1 - 2', result: closeTo(-1, epsilon));
      check(evaluator).parseSuccess('1 - 2 - 3', result: closeTo(-4, epsilon));
      check(evaluator)
          .parseSuccess('1 - 2 - 3 - 4', result: closeTo(-8, epsilon));
      check(evaluator)
          .parseSuccess('1 - 2 - 3 - 4 - 5', result: closeTo(-13, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('1 -', message: 'end of input expected', position: 2);
      check(
        evaluator,
      ).parseFailure('1 - 2 -', message: 'end of input expected', position: 6);
    });
  });
  group('mul', () {
    test('parser', () {
      check(parser).parseSuccess('1 * 2', result: ['1', '*', '2']);
      check(parser).parseSuccess(
        '1 * 2 * 3',
        result: [
          ['1', '*', '2'],
          '*',
          '3',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('2 * 3', result: closeTo(6, epsilon));
      check(evaluator).parseSuccess('2 * -4', result: closeTo(-8, epsilon));
    });
    test('evaluator many', () {
      check(evaluator).parseSuccess('1 * 2', result: closeTo(2, epsilon));
      check(evaluator).parseSuccess('1 * 2 * 3', result: closeTo(6, epsilon));
      check(evaluator)
          .parseSuccess('1 * 2 * 3 * 4', result: closeTo(24, epsilon));
      check(evaluator)
          .parseSuccess('1 * 2 * 3 * 4 * 5', result: closeTo(120, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('1 *', message: 'end of input expected', position: 2);
      check(
        evaluator,
      ).parseFailure('1 * 2 *', message: 'end of input expected', position: 6);
    });
  });
  group('div', () {
    test('parser', () {
      check(parser).parseSuccess('1 / 2', result: ['1', '/', '2']);
      check(parser).parseSuccess(
        '1 / 2 / 3',
        result: [
          ['1', '/', '2'],
          '/',
          '3',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('12 / 3', result: closeTo(4, epsilon));
      check(evaluator).parseSuccess('-16 / -4', result: closeTo(4, epsilon));
    });
    test('evaluator many', () {
      check(evaluator).parseSuccess('100 / 2', result: closeTo(50, epsilon));
      check(evaluator)
          .parseSuccess('100 / 2 / 2', result: closeTo(25, epsilon));
      check(evaluator)
          .parseSuccess('100 / 2 / 2 / 5', result: closeTo(5, epsilon));
      check(evaluator)
          .parseSuccess('100 / 2 / 2 / 5 / 5', result: closeTo(1, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('1 /', message: 'end of input expected', position: 2);
      check(
        evaluator,
      ).parseFailure('1 / 2 /', message: 'end of input expected', position: 6);
    });
  });
  group('pow', () {
    test('parser', () {
      check(parser).parseSuccess('1 ^ 2', result: ['1', '^', '2']);
      check(parser).parseSuccess(
        '1 ^ 2 ^ 3',
        result: [
          '1',
          '^',
          ['2', '^', '3'],
        ],
      );
      check(parser).parseSuccess(
        '-1 ^ 2',
        result: [
          '-',
          ['1', '^', '2'],
        ],
      );
      check(parser).parseSuccess(
        '(-1) ^ 2',
        result: [
          [
            '(',
            ['-', '1'],
            ')',
          ],
          '^',
          '2',
        ],
      );
      check(parser).parseSuccess(
        '2 ^ -3',
        result: [
          '2',
          '^',
          ['-', '3'],
        ],
      );
      check(parser).parseSuccess(
        '2 ^ -3 ^ 2',
        result: [
          '2',
          '^',
          [
            '-',
            ['3', '^', '2'],
          ],
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('2 ^ 3', result: closeTo(8, epsilon));
      check(evaluator).parseSuccess('-2 ^ 2', result: closeTo(-4, epsilon));
      check(evaluator).parseSuccess('(-2) ^ 2', result: closeTo(4, epsilon));
      check(evaluator).parseSuccess('-2 ^ 3', result: closeTo(-8, epsilon));
      check(evaluator).parseSuccess('(-2) ^ 3', result: closeTo(-8, epsilon));
      check(evaluator)
          .parseSuccess('-2 ^ (-3)', result: closeTo(-0.125, epsilon));
      check(evaluator)
          .parseSuccess('(-2) ^ (-3)', result: closeTo(-0.125, epsilon));
      check(evaluator).parseSuccess('2 ^ -3', result: closeTo(0.125, epsilon));
      check(evaluator)
          .parseSuccess('-2 ^ -3', result: closeTo(-0.125, epsilon));
      check(evaluator).parseSuccess('2 ^ --3', result: closeTo(8, epsilon));
      check(
        evaluator,
      ).parseSuccess('2 ^ -2 ^ 3', result: closeTo(math.pow(2, -8), epsilon));
    });
    test('evaluator many', () {
      check(evaluator).parseSuccess('4 ^ 3', result: closeTo(64, epsilon));
      check(evaluator)
          .parseSuccess('4 ^ 3 ^ 2', result: closeTo(262144, epsilon));
      check(evaluator)
          .parseSuccess('4 ^ 3 ^ 2 ^ 1', result: closeTo(262144, epsilon));
      check(evaluator)
          .parseSuccess('4 ^ 3 ^ 2 ^ 1 ^ 0', result: closeTo(262144, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('1 ^', message: 'end of input expected', position: 2);
      check(
        evaluator,
      ).parseFailure('1 ^ 2 ^', message: 'end of input expected', position: 6);
      check(evaluator)
          .parseFailure('2 ^ -', message: 'end of input expected', position: 2);
    });
  });
  group('parens', () {
    test('parser', () {
      check(parser).parseSuccess('(1)', result: ['(', '1', ')']);
      check(parser).parseSuccess(
        '(1 + 2)',
        result: [
          '(',
          ['1', '+', '2'],
          ')',
        ],
      );
      check(parser).parseSuccess(
        '((1))',
        result: [
          '(',
          ['(', '1', ')'],
          ')',
        ],
      );
      check(parser).parseSuccess(
        '((1 + 2))',
        result: [
          '(',
          [
            '(',
            ['1', '+', '2'],
            ')',
          ],
          ')',
        ],
      );
      check(parser).parseSuccess(
        '2 * (3 + 4)',
        result: [
          '2',
          '*',
          [
            '(',
            ['3', '+', '4'],
            ')',
          ],
        ],
      );
      check(parser).parseSuccess(
        '(2 + 3) * 4',
        result: [
          [
            '(',
            ['2', '+', '3'],
            ')',
          ],
          '*',
          '4',
        ],
      );
      check(parser).parseSuccess(
        '6 / (2 + 4)',
        result: [
          '6',
          '/',
          [
            '(',
            ['2', '+', '4'],
            ')',
          ],
        ],
      );
      check(parser).parseSuccess(
        '(2 + 6) / 2',
        result: [
          [
            '(',
            ['2', '+', '6'],
            ')',
          ],
          '/',
          '2',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('(1)', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('(1 + 2)', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('((1))', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('((1 + 2))', result: closeTo(3, epsilon));
      check(evaluator)
          .parseSuccess('2 * (3 + 4)', result: closeTo(14, epsilon));
      check(evaluator)
          .parseSuccess('(2 + 3) * 4', result: closeTo(20, epsilon));
      check(evaluator).parseSuccess('6 / (2 + 4)', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('(2 + 6) / 2', result: closeTo(4, epsilon));
    });
    test('error', () {
      check(evaluator).parseFailure('(', message: 'number expected');
      check(evaluator).parseFailure('()', message: 'number expected');
      check(evaluator).parseFailure('(1', message: 'number expected');
      check(evaluator).parseFailure('((', message: 'number expected');
      check(evaluator).parseFailure('((2', message: 'number expected');
      check(evaluator).parseFailure('((2)', message: 'number expected');
    });
  });
  group('sqrt', () {
    test('parser', () {
      check(parser).parseSuccess('sqrt(4)', result: ['sqrt(', '4', ')']);
      check(parser).parseSuccess(
        'sqrt(1 + 3)',
        result: [
          'sqrt(',
          ['1', '+', '3'],
          ')',
        ],
      );
      check(parser).parseSuccess(
        '1 + sqrt(16)',
        result: [
          '1',
          '+',
          ['sqrt(', '16', ')'],
        ],
      );
      check(parser).parseSuccess(
        'sqrt(sqrt(16))',
        result: [
          'sqrt(',
          ['sqrt(', '16', ')'],
          ')',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('sqrt(4)', result: closeTo(2, epsilon));
      check(evaluator).parseSuccess('sqrt(1 + 3)', result: closeTo(2, epsilon));
      check(evaluator)
          .parseSuccess('1 + sqrt(16)', result: closeTo(5, epsilon));
      check(evaluator)
          .parseSuccess('sqrt(sqrt(16))', result: closeTo(2, epsilon));
    });
    test('error', () {
      check(evaluator).parseFailure('sqrt(', message: 'number expected');
      check(evaluator).parseFailure('sqrt()', message: 'number expected');
      check(evaluator).parseFailure('sqrt(1', message: 'number expected');
      check(evaluator).parseFailure('sqrt(sqrt(', message: 'number expected');
      check(evaluator).parseFailure('sqrt(sqrt(1', message: 'number expected');
      check(evaluator).parseFailure('sqrt(sqrt(1)', message: 'number expected');
    });
  });
  group('postfix add', () {
    test('parser', () {
      check(parser).parseSuccess('0++', result: ['0', '++']);
      check(parser).parseSuccess(
        '0++++',
        result: [
          ['0', '++'],
          '++',
        ],
      );
      check(parser).parseSuccess(
        '0++++++',
        result: [
          [
            ['0', '++'],
            '++',
          ],
          '++',
        ],
      );
      check(parser).parseSuccess(
        '0+++1',
        result: [
          ['0', '++'],
          '+',
          '1',
        ],
      );
      check(parser).parseSuccess(
        '0+++++1',
        result: [
          [
            ['0', '++'],
            '++',
          ],
          '+',
          '1',
        ],
      );
      check(parser).parseSuccess(
        '0+++++++1',
        result: [
          [
            [
              ['0', '++'],
              '++',
            ],
            '++',
          ],
          '+',
          '1',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('0++', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('0++++', result: closeTo(2, epsilon));
      check(evaluator).parseSuccess('0++++++', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('0+++1', result: closeTo(2, epsilon));
      check(evaluator).parseSuccess('0+++++1', result: closeTo(3, epsilon));
      check(evaluator).parseSuccess('0+++++++1', result: closeTo(4, epsilon));
    });
    test('error', () {
      check(evaluator).parseFailure('++', message: 'number expected');
      check(evaluator)
          .parseFailure('0+++', message: 'end of input expected', position: 3);
    });
  });
  group('postfix sub', () {
    test('parser', () {
      check(parser).parseSuccess('0--', result: ['0', '--']);
      check(parser).parseSuccess(
        '0----',
        result: [
          ['0', '--'],
          '--',
        ],
      );
      check(parser).parseSuccess(
        '0------',
        result: [
          [
            ['0', '--'],
            '--',
          ],
          '--',
        ],
      );
      check(parser).parseSuccess(
        '0---1',
        result: [
          ['0', '--'],
          '-',
          '1',
        ],
      );
      check(parser).parseSuccess(
        '0-----1',
        result: [
          [
            ['0', '--'],
            '--',
          ],
          '-',
          '1',
        ],
      );
      check(parser).parseSuccess(
        '0-------1',
        result: [
          [
            [
              ['0', '--'],
              '--',
            ],
            '--',
          ],
          '-',
          '1',
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('1--', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('2----', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('3------', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('2---1', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('3-----1', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('4-------1', result: closeTo(0, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('--', message: 'number expected', position: 2);
      check(evaluator)
          .parseFailure('0---', message: 'end of input expected', position: 3);
    });
  });
  group('negate', () {
    test('parser', () {
      check(parser).parseSuccess('1', result: '1');
      check(parser).parseSuccess('-1', result: ['-', '1']);
      check(parser).parseSuccess(
        '--1',
        result: [
          '-',
          ['-', '1'],
        ],
      );
      check(parser).parseSuccess(
        '---1',
        result: [
          '-',
          [
            '-',
            ['-', '1'],
          ],
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('1', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('-1', result: closeTo(-1, epsilon));
      check(evaluator).parseSuccess('--1', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('---1', result: closeTo(-1, epsilon));
    });
    test('error', () {
      check(evaluator)
          .parseFailure('-', message: 'number expected', position: 1);
      check(evaluator)
          .parseFailure('--', message: 'number expected', position: 2);
      check(evaluator)
          .parseFailure('+2', message: 'number expected', position: 0);
    });
  });
  group('number', () {
    test('parser', () {
      check(parser).parseSuccess('0', result: '0');
      check(parser).parseSuccess('0.1', result: '0.1');
      check(parser).parseSuccess('-1', result: ['-', '1']);
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('0', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('0.0', result: closeTo(0, epsilon));
      check(evaluator).parseSuccess('1', result: closeTo(1, epsilon));
      check(evaluator).parseSuccess('1.2', result: closeTo(1.2, epsilon));
      check(evaluator).parseSuccess('34', result: closeTo(34, epsilon));
      check(evaluator).parseSuccess('34.7', result: closeTo(34.7, epsilon));
      check(evaluator).parseSuccess('56.78', result: closeTo(56.78, epsilon));
    });
    test('error', () {
      check(evaluator).parseFailure('', message: 'number expected');
      check(evaluator)
          .parseFailure('-', message: 'number expected', position: 1);
      check(evaluator).parseFailure('(', message: 'number expected');
      check(evaluator)
          .parseFailure('0.', message: 'end of input expected', position: 1);
    });
  });
  group('priority', () {
    test('parser', () {
      check(parser).parseSuccess(
        '2 * 3 + 4',
        result: [
          ['2', '*', '3'],
          '+',
          '4',
        ],
      );
      check(parser).parseSuccess(
        '2 + 3 * 4',
        result: [
          '2',
          '+',
          ['3', '*', '4'],
        ],
      );
      check(parser).parseSuccess(
        '-2 ^ 2',
        result: [
          '-',
          ['2', '^', '2'],
        ],
      );
      check(parser).parseSuccess(
        '(-2) ^ 2',
        result: [
          [
            '(',
            ['-', '2'],
            ')',
          ],
          '^',
          '2',
        ],
      );
      check(parser).parseSuccess(
        '2 ^ -3 * 4',
        result: [
          [
            '2',
            '^',
            ['-', '3'],
          ],
          '*',
          '4',
        ],
      );
      check(parser).parseSuccess(
        '2 ^ -3++',
        result: [
          '2',
          '^',
          [
            '-',
            ['3', '++'],
          ],
        ],
      );
      check(parser).parseSuccess(
        '2 ^ 3 ^ -4 ^ 5 ^ -6',
        result: [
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
        ],
      );
    });
    test('evaluator', () {
      check(evaluator).parseSuccess('2 * 3 + 4', result: closeTo(10, epsilon));
      check(evaluator).parseSuccess('2 + 3 * 4', result: closeTo(14, epsilon));
      check(evaluator).parseSuccess('6 / 3 + 4', result: closeTo(6, epsilon));
      check(evaluator).parseSuccess('2 + 6 / 2', result: closeTo(5, epsilon));
      check(evaluator).parseSuccess('-2 ^ 2', result: closeTo(-4, epsilon));
      check(evaluator).parseSuccess('(-2) ^ 2', result: closeTo(4, epsilon));
      check(evaluator)
          .parseSuccess('2 ^ -3 * 4', result: closeTo(0.5, epsilon));
      check(evaluator)
          .parseSuccess('2 ^ -3++', result: closeTo(0.0625, epsilon));
      check(evaluator).parseSuccess('-2++', result: closeTo(-3, epsilon));
      check(evaluator).parseSuccess('(-2)++', result: closeTo(-1, epsilon));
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
      check(multi).parseSuccess(
        '~2 ^ 3',
        result: [
          ['~', '2'],
          '^',
          '3',
        ],
      );
      check(multi).parseSuccess(
        '-2 ^ 3',
        result: [
          '-',
          ['2', '^', '3'],
        ],
      );
      check(multi).parseSuccess(
        '2 ^ ~3 ^ 4',
        result: [
          '2',
          '^',
          [
            ['~', '3'],
            '^',
            '4',
          ],
        ],
      );
      check(multi).parseSuccess(
        '2 ^ -3 ^ 4',
        result: [
          '2',
          '^',
          [
            '-',
            ['3', '^', '4'],
          ],
        ],
      );
      check(multi).parseSuccess(
        '-~2',
        result: [
          '-',
          ['~', '2'],
        ],
      );
      check(multi).parseFailure('~-2 ^ 3', position: 1);
      check(multi).parseSuccess(
        '~(-2 ^ 3)',
        result: [
          '~',
          [
            '-',
            ['2', '^', '3'],
          ],
        ],
      );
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
      check(parser).parseSuccess(
        '~-2 ^ 3',
        result: [
          '~',
          [
            '-',
            ['2', '^', '3'],
          ],
        ],
      );
      check(parser).parseSuccess(
        '2 ^ ~-3 ^ 4',
        result: [
          '2',
          '^',
          [
            '~',
            [
              '-',
              ['3', '^', '4'],
            ],
          ],
        ],
      );
    });
    test('left-associative infix above prefix', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(digit());
      builder.group().left(char('*'), (a, op, b) => '($a$op$b)');
      builder.group().prefix(char('-'), (op, a) => '($op$a)');
      builder.group().left(char('+'), (a, op, b) => '($a$op$b)');
      final parser = builder.build().end();

      check(linter(parser)).isEmpty;
      check(parser).parseSuccess('-2*3', result: '(-(2*3))');
      check(parser).parseSuccess('2*-3', result: '(2*(-3))');
      check(parser).parseSuccess('2*3*-4', result: '((2*3)*(-4))');
      check(parser).parseSuccess('2*-3*4', result: '(2*(-(3*4)))');
      check(parser).parseSuccess('1+2*-3*4+5', result: '((1+(2*(-(3*4))))+5)');
      check(parser).parseFailure('2*-', position: 1);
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
      check(parser).parseSuccess('2^-3*4', result: '(2^(-(3*4)))');
      check(parser).parseSuccess('2*~3=4', result: '(2*(~(3=4)))');
      check(parser).parseSuccess('2^-3=~4', result: '((2^(-3))=(~4))');
      check(parser).parseSuccess('2^~-3^4', result: '(2^(~(-(3^4))))');
      check(parser).parseSuccess('-2^~3=4', result: '(-(2^(~(3=4))))');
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
      check(parser).parseSuccess('2*3^-4', result: '(2*(3^(-4)))');
      check(parser).parseSuccess('2^-3*4', result: '(2^(-(3*4)))');
      check(parser).parseSuccess('2*-3^4', result: '(2*(-(3^4)))');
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
      check(parser).parseSuccess('!~a?', result: '(!(~(a)))?');
      check(parser).parseSuccess('~!a^!b', result: '(~(!(a))^!(b))');
      check(parser).parseSuccess('a+!~b^~c?', result: '(a+(!(~(b))^(~(c))?))');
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
        check(parser).parseSuccess('-a!?', result: '(-((a!)?))');
        check(parser).parseFailure('a?!', position: 2);
        check(parser).parseFailure('-a?!', position: 3);
      });
      test('right > postfix > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().right(char('^'), (a, op, b) => '($a$op$b)');
        builder.group().postfix(char('!'), (v, op) => '($v$op)');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(linter(parser)).isEmpty;
        check(parser).parseFailure('2!^3', position: 2);
        check(parser).parseFailure('-2!^3', position: 3);
        check(parser).parseSuccess('2^-3!', result: '(2^(-(3!)))');
        check(parser).parseFailure('2^-3!^4', position: 5);
      });
      test('left > postfix > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().left(char('*'), (a, op, b) => '($a$op$b)');
        builder.group().postfix(char('!'), (v, op) => '($v$op)');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(linter(parser)).isEmpty;
        check(parser).parseFailure('2!*3', position: 2);
        check(parser).parseFailure('-2!*3', position: 3);
        check(parser).parseSuccess('2*-3!', result: '(2*(-(3!)))');
        check(parser).parseFailure('2*-3!*4', position: 5);
      });
      test('right > optional > prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().right(char('^'), (a, op, b) => '($a$op$b)');
        builder.group().optional('0');
        builder.group().prefix(char('-'), (op, v) => '($op$v)');
        final parser = builder.build().end();

        check(parser).parseFailure('^2', position: 0);
        check(parser).parseFailure('-^2', position: 1);
        check(parser).parseSuccess('-', result: '(-0)');
        check(parser).parseSuccess('2^-', result: '(2^(-0))');
      });
    });
    group('backward compatibility', () {
      test('overlapping prefixes across groups preserve outer precedence', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().prefix(char('-'), (_, v) => 'neg($v)');
        builder.group().prefix(string('--'), (_, v) => 'dec($v)');
        final parser = builder.build().end();

        check(parser).parseSuccess('-1', result: 'neg(1)');
        check(parser).parseSuccess('--1', result: 'dec(1)');
        check(parser).parseSuccess('---1', result: 'dec(neg(1))');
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

        check(parser).parseSuccess('-2', result: 'Neg(Num(2))');
        check(parser).parseSuccess('-2^3', result: 'Neg(Pow(Num(2),Num(3)))');
        check(parser).parseSuccess('2^-3', result: 'Pow(Num(2),Num(-3))');
        check(parser)
            .parseSuccess('2^-3^2', result: 'Pow(Num(2),Pow(Num(-3),Num(2)))');
        check(
          parser,
        ).parseSuccess('2^-x^2', result: 'Pow(Num(2),Neg(Pow(Var(x),Num(2))))');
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

        check(parser).parseSuccess('-2^3', result: 'Neg(Pow(2,3))');
        check(parser).parseSuccess('2^-3', result: 'Pow(2,Neg(3))');
        check(parser).parseSuccess('2^--3', result: 'Pow(2,Neg(Neg(3)))');
        check(parser).parseSuccess('2^-3^2', result: 'Pow(2,Neg(Pow(3,2)))');
      });
      test('failure positions with trimmed or multi-token prefixes', () {
        final trimmed = ExpressionBuilder<String>()
          ..primitive(digit())
          ..group().prefix(char('-').trim(), (_, v) => '(-$v)');
        check(trimmed.build().end())
            .parseFailure('   x', position: 0, message: 'digit expected');

        final multiToken = ExpressionBuilder<String>()
          ..primitive(digit())
          ..group().prefix(seq2(char('-'), char('>')), (_, v) => '(->$v)');
        check(multiToken.build().end())
            .parseFailure('-1', position: 0, message: 'digit expected');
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
        check(multiParser).parseSuccess('[1]', result: 'single(1)');
        check(multiParser).parseSuccess('[[1]]', result: 'single(single(1))');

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
        check(parser).parseSuccess('2^-(3)', result: '(2^(-[3]))');
        check(parser).parseSuccess('(1)^2', result: '([1]^2)');
        check(parser).parseSuccess('<1>^2', result: '(<1>^2)');
      });
    });
  });
  group('builder', () {
    test('empty', () {
      final builder = ExpressionBuilder<String>();
      check(
        builder.build,
      ).throwsAssertionError(message: 'At least one primitive parser expected');
    }, skip: !hasAssertionsEnabled());
    test('no primitive', () {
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
      check(p1).parseSuccess('5', result: '5');

      final emptyGroup = ExpressionBuilder<String>()..primitive(digit());
      final _ = emptyGroup.group();
      final p2 = emptyGroup.build().end();
      check(Analyzer(p2).parsers.whereType<SettableParser<Object?>>()).isEmpty;
      check(p2).parseSuccess('5', result: '5');
    });
    test('wrapper only', () {
      final builder = ExpressionBuilder<String>()
        ..primitive(digit())
        ..wrapper(char('('), char(')'), (_, v, _) => '[$v]');
      final parser = builder.build().end();
      check(linter(parser)).isEmpty;
      check(Analyzer(parser).parsers.whereType<SettableParser<Object?>>())
          .isEmpty;
      check(parser).parseSuccess('1', result: '1');
      check(parser).parseSuccess('((1))', result: '[[1]]');
    });
    test('loopback', () {
      final builder = ExpressionBuilder<String>();
      builder.primitive(seq2(char('a'), builder.loopback).flatten());
      builder.primitive(char('b'));
      final parser = builder.build();
      check(parser).parseSuccess('b', result: 'b');
      check(parser).parseSuccess('ab', result: 'ab');
      check(parser).parseSuccess('aab', result: 'aab');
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
      check(first).parseSuccess('2^-@1[0]', result: '(2^(-@(1[0])))');
      check(first).parseFailure('1+2', position: 1);
      check(second)
          .parseSuccess('1+2^-@1[0+1]', result: '(1+(2^(-@(1[(0+1)]))))');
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

      check(first).parseSuccess('1+2', result: '[1+2]');
      check(first).parseSuccess('(1+2)', result: '([1+2])');
      check(first).parseFailure('1-2', position: 1);
      check(second).parseSuccess('(1+2)-3', result: '[([1+2])-3]');
      check(first).parseSuccess('(1+2)', result: '([1+2])');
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
      check(first).parseSuccess(
        '2^-3',
        result: [
          '2',
          '^',
          ['-', '3'],
        ],
      );
      check(first).parseFailure('1+2', position: 1);
      check(second).parseSuccess(
        '1+2^-3',
        result: [
          '1',
          '+',
          [
            '2',
            '^',
            ['-', '3'],
          ],
        ],
      );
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
      check(prefixOnly).parseSuccess('1', result: '1');
      check(prefixOnly).parseSuccess('-1', result: ['-', '1']);
      check(prefixOnly).parseSuccess(
        '--1',
        result: [
          '-',
          ['-', '1'],
        ],
      );
      check(prefixOnly).parseSuccess(
        '-(-1)',
        result: [
          '-',
          [
            '(',
            ['-', '1'],
            ')',
          ],
        ],
      );
      check(prefixOnly)
          .parseFailure('-', message: 'digit expected', position: 1);
    });
    group('epsilon', () {
      test('primitive', () {
        final builder = ExpressionBuilder<String>();
        builder
          ..primitive(noneOf('()'))
          ..primitive(epsilonWith('*'))
          ..wrapper(char('('), char(')'), (_, v, _) => '[$v]');
        final parser = builder.build().end();
        check(parser).parseSuccess('', result: '*');
        check(parser).parseSuccess('a', result: 'a');
        check(parser).parseSuccess('(a)', result: '[a]');
        check(parser).parseSuccess('((a))', result: '[[a]]');
        check(parser).parseSuccess('()', result: '[*]');
        check(parser).parseSuccess('(())', result: '[[*]]');
      });
      test('left', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(any());
        builder.group().left(epsilonWith(null), (a, _, b) => '[$a$b]');
        final parser = builder.build().end();
        check(parser).parseFailure('');
        check(parser).parseSuccess('a', result: 'a');
        check(parser).parseSuccess('ab', result: '[ab]');
        check(parser).parseSuccess('abc', result: '[[ab]c]');
        check(parser).parseSuccess('abcd', result: '[[[ab]c]d]');
      });
      test('right', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(any());
        builder.group().right(epsilonWith(null), (a, _, b) => '[$a$b]');
        final parser = builder.build().end();
        check(parser).parseFailure('');
        check(parser).parseSuccess('a', result: 'a');
        check(parser).parseSuccess('ab', result: '[ab]');
        check(parser).parseSuccess('abc', result: '[a[bc]]');
        check(parser).parseSuccess('abcd', result: '[a[b[cd]]]');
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
        check(parser).parseSuccess('', result: '∅');
        check(parser).parseSuccess('()', result: '(∅)');
        check(parser).parseSuccess('1', result: '1');
        check(parser).parseSuccess('(1)', result: '(1)');
      });
      test('before prefix', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group().optional('∅');
        builder.group().prefix(char('-'), (_, v) => '(-$v)');
        final parser = builder.build().end();
        check(parser).parseSuccess('', result: '∅');
        check(parser).parseSuccess('1', result: '1');
        check(parser).parseSuccess('-', result: '(-∅)');
        check(parser).parseSuccess('--', result: '(-(-∅))');
        check(parser).parseSuccess('-1', result: '(-1)');
      });
      test('with prefix before left', () {
        final builder = ExpressionBuilder<String>();
        builder.primitive(digit());
        builder.group()
          ..prefix(char('-'), (_, v) => '(-$v)')
          ..optional('∅');
        builder.group().left(char('+'), (l, _, r) => '($l+$r)');
        final parser = builder.build().end();
        check(parser).parseSuccess('', result: '∅');
        check(parser).parseSuccess('1', result: '1');
        check(parser).parseFailure('-', position: 0);
        check(parser).parseSuccess('-1', result: '(-1)');
        check(parser).parseSuccess('+', result: '(∅+∅)');
        check(parser).parseSuccess('1+-2', result: '(1+(-2))');
      });
      test('repeated', () {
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
      check(parser).parseSuccess('', result: '∅');
      check(parser).parseSuccess('a', result: 'a');
      check(parser).parseSuccess('ab', result: '[ab]');
      check(parser).parseSuccess('abc', result: '[[ab]c]');
      check(parser).parseSuccess('a&b', result: '(a&b)');
      check(parser).parseSuccess('a&b&c', result: '(a&(b&c))');
      check(parser).parseSuccess('a|b', result: '(a|b)');
      check(parser).parseSuccess('a|b|c', result: '((a|b)|c)');
      check(parser).parseSuccess('a?', result: '(a)?');
      check(parser).parseSuccess('a??', result: '((a)?)?');
      check(parser).parseSuccess('!a', result: '!(a)');
      check(parser).parseSuccess('!!a', result: '!(!(a))');
      check(parser).parseSuccess('!a?', result: '(!(a))?');
      check(parser).parseSuccess('!a|b', result: '(!(a)|b)');
      check(parser).parseSuccess('a&!b', result: '(a&!(b))');
      check(parser).parseFailure('!', position: 0);
      check(parser).parseFailure('!!', position: 0);
      check(parser).parseFailure('(!)', position: 1);
      check(parser).parseFailure('a!', position: 1);
      check(parser).parseFailure('a|!', position: 2);
      check(parser).parseSuccess('()', result: '(∅)');
      check(parser).parseSuccess('(a)', result: '(a)');
      check(parser).parseSuccess('(ab)', result: '([ab])');
      check(parser).parseSuccess('(abc)', result: '([[ab]c])');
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
