import 'dart:typed_data';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/not.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  group('single', () {
    variation<SingleCharacterParser>(
      'default',
      pattern('y'),
      accept: ['y'],
      reject: ['x', 'z', '5', 'Y', '\x00', '😮'],
      message: '[y] expected',
      predicate: const SingleCharPredicate(121),
    );
    variation<SingleCharacterParser>(
      'ignore-case',
      pattern('a', ignoreCase: true),
      accept: ['a', 'A'],
      reject: ['b', 'B', '\x00', '&'],
      predicate: LookupCharPredicate(65, 97, Uint32List.fromList([1, 1])),
    );
    variation<UnicodeCharacterParser>(
      'unicode',
      pattern('😮', unicode: true),
      accept: ['😮'],
      reject: ['x', 'z', '5', '\x00', '😃'],
      message: '[😮] expected',
      predicate: const SingleCharPredicate(128558),
    );
    variation<SingleCharacterParser>(
      'negated',
      pattern('^y'),
      accept: ['x', 'z', '5', '\x00'],
      reject: ['y'],
      message: '[^y] expected',
      predicate: const NotCharPredicate(SingleCharPredicate(121)),
    );
  });
  group('multiple', () {
    variation<SingleCharacterParser>(
      'default',
      pattern('ab-'),
      accept: ['a', 'b', '-'],
      reject: ['d', 'e', 'A', 'B', 'f'],
      message: '[ab-] expected',
      predicate: LookupCharPredicate(45, 98, Uint32List.fromList([1, 3145728])),
    );
    variation<SingleCharacterParser>(
      'ignore-case',
      pattern('ab-', ignoreCase: true),
      accept: ['a', 'A', 'b', 'B', '-'],
      reject: ['c', 'C', '\x00', '&'],
      predicate: LookupCharPredicate(
        45,
        98,
        Uint32List.fromList([3145729, 3145728]),
      ),
    );
    variation<UnicodeCharacterParser>(
      'unicode',
      pattern('y😃💕', unicode: true),
      accept: ['y', '😃', '💕'],
      reject: ['x', 'z', '💞'],
      message: '[y😃💕] expected',
      whichPredicate: .it()..isA<RangesCharPredicate>(),
    );
    variation<SingleCharacterParser>(
      'negated',
      pattern('^ab-'),
      accept: ['d', 'e', 'f'],
      reject: ['a', 'b', '-'],
      message: '[^ab-] expected',
      predicate: NotCharPredicate(
        LookupCharPredicate(45, 98, Uint32List.fromList([1, 3145728])),
      ),
    );
  });
  group('range', () {
    variation<SingleCharacterParser>(
      'default',
      pattern('a-c'),
      accept: ['a', 'b', 'c'],
      reject: ['d', 'e', 'f'],
      message: '[a-c] expected',
      predicate: const RangeCharPredicate(97, 99),
    );
    variation<SingleCharacterParser>(
      'negated',
      pattern('^a-c'),
      accept: ['d', 'e', 'f'],
      reject: ['a', 'b', 'c'],
      message: '[^a-c] expected',
      predicate: const NotCharPredicate(RangeCharPredicate(97, 99)),
    );
    variation<SingleCharacterParser>(
      'overlapping',
      pattern('b-da-c'),
      accept: ['a', 'b', 'c', 'd'],
      reject: ['e', 'f', 'g'],
      message: '[b-da-c] expected',
      predicate: const RangeCharPredicate(97, 100),
    );
    variation<SingleCharacterParser>(
      'adjacent',
      pattern('c-ea-c'),
      accept: ['a', 'b', 'c', 'd', 'e'],
      reject: ['f'],
      message: '[c-ea-c] expected',
      predicate: const RangeCharPredicate(97, 101),
    );
    variation<SingleCharacterParser>(
      'prefix',
      pattern('a-ea-c'),
      accept: ['a', 'b', 'c', 'd', 'e'],
      reject: ['f'],
      message: '[a-ea-c] expected',
      predicate: const RangeCharPredicate(97, 101),
    );
    variation<SingleCharacterParser>(
      'postfix',
      pattern('a-ec-e'),
      accept: ['a', 'b', 'c', 'd', 'e'],
      reject: ['f'],
      message: '[a-ec-e] expected',
      predicate: const RangeCharPredicate(97, 101),
    );
    variation<SingleCharacterParser>(
      'contained',
      pattern('a-ec-d'),
      accept: ['a', 'b', 'c', 'd', 'e'],
      reject: ['f'],
      message: '[a-ec-d] expected',
      predicate: const RangeCharPredicate(97, 101),
    );
    variation<SingleCharacterParser>(
      'contained (negated)',
      pattern('^a-ec-d'),
      accept: ['f'],
      reject: ['a', 'b', 'c', 'd', 'e'],
      message: '[^a-ec-d] expected',
      predicate: const NotCharPredicate(RangeCharPredicate(97, 101)),
    );
    variation<SingleCharacterParser>(
      'repeated',
      pattern('a-ea-e'),
      accept: ['a', 'b', 'c', 'd', 'e'],
      reject: ['f'],
      message: '[a-ea-e] expected',
      predicate: const RangeCharPredicate(97, 101),
    );
    variation<SingleCharacterParser>(
      'composed',
      pattern('ac-df-'),
      accept: ['a', 'c', 'd', 'f', '-'],
      reject: ['b', 'e', 'g'],
      message: '[ac-df-] expected',
      predicate: LookupCharPredicate(
        45,
        102,
        Uint32List.fromList([1, 47185920]),
      ),
    );
    variation<SingleCharacterParser>(
      'ignore-case',
      pattern('b-d', ignoreCase: true),
      accept: ['b', 'c', 'd', 'B', 'C', 'D'],
      reject: ['a', 'A', 'e', 'E', '1'],
      message: '[b-d] (case-insensitive) expected',
      whichPredicate: .it()..isA<LookupCharPredicate>(),
    );
    variation<SingleCharacterParser>(
      'boundary crossing, ignore-case',
      pattern('[-b', ignoreCase: true),
      accept: ['[', r'\', ']', '^', '_', '`', 'a', 'b', 'A', 'B'],
      reject: ['Z', 'c', 'C', '0'],
      message: '[[-b] (case-insensitive) expected',
      whichPredicate: .it()..isA<LookupCharPredicate>(),
    );
    variation<SingleCharacterParser>(
      'spanning letters, ignore-case',
      pattern('A-z', ignoreCase: true),
      accept: ['A', 'Z', '[', r'\', ']', '^', '_', '`', 'a', 'z'],
      reject: ['@', '{', '0'],
      message: '[A-z] (case-insensitive) expected',
      predicate: const RangeCharPredicate(65, 122),
    );
    variation<UnicodeCharacterParser>(
      'unicode, ignore-case',
      pattern('а-в', ignoreCase: true, unicode: true),
      accept: ['а', 'б', 'в', 'А', 'Б', 'В'],
      reject: ['г', 'Г', 'a', 'A'],
      message: '[а-в] (case-insensitive) expected',
      whichPredicate: .it()..isA<LookupCharPredicate>(),
    );
  });
  group('everything', () {
    variation<AnySingleCharacterParser>(
      'default',
      pattern('\u{0000}-\u{ffff}'),
      accept: ['\u{0000}', '\u{ffff}'],
      reject: [],
      message: '[\\x00-\u{ffff}] expected',
      predicate: const ConstantCharPredicate(true),
    );
    variation<AnySingleCharacterParser>(
      'ignore-case',
      pattern('\u{0000}-\u{ffff}', ignoreCase: true),
      accept: ['\u{0000}', '\u{ffff}'],
      reject: [],
      message: '[\\x00-\u{ffff}] (case-insensitive) expected',
      predicate: const ConstantCharPredicate(true),
    );
    variation<AnyUnicodeCharacterParser>(
      'unicode',
      pattern('\u{0000}-\u{10ffff}', unicode: true),
      accept: ['\u{0000}', '\u{ffff}', '\u{10ffff}'],
      reject: [],
      message: '[\\x00-\u{10ffff}] expected',
      predicate: const ConstantCharPredicate(true),
    );
    variation<SingleCharacterParser>(
      'negated',
      pattern('^\u{0000}-\u{ffff}'),
      accept: [],
      reject: ['\u{0000}', '\u{ffff}'],
      message: '[^\\x00-\u{ffff}] expected',
      predicate: const ConstantCharPredicate(false),
    );
    variation<UnicodeCharacterParser>(
      'negated, unicode',
      pattern('^\u{0000}-\u{10ffff}', unicode: true),
      accept: [],
      reject: ['\u{0000}', '\u{ffff}', '\u{10ffff}'],
      message: '[^\\x00-\u{10ffff}] expected',
      predicate: const ConstantCharPredicate(false),
    );
    variation<SingleCharacterParser>(
      'almost everything',
      pattern('\u{0001}-\u{ffff}'),
      accept: ['\u{0001}', '\u{ffff}'],
      reject: ['\u{0000}'],
      message: '[\\x01-\u{ffff}] expected',
      predicate: const RangeCharPredicate(1, 0xffff),
    );
  });
  group('nothing', () {
    variation<SingleCharacterParser>(
      'default',
      // ignore: petitparser_tools/invalid_pattern
      pattern(''),
      accept: [],
      reject: ['\u{0000}', '\u{ffff}'],
      message: '[] expected',
      predicate: const ConstantCharPredicate(false),
    );
    variation<UnicodeCharacterParser>(
      'unicode',
      // ignore: petitparser_tools/invalid_pattern
      pattern('', unicode: true),
      accept: [],
      reject: ['\u{0000}', '\u{ffff}'],
      message: '[] expected',
      predicate: const ConstantCharPredicate(false),
    );
    variation<AnySingleCharacterParser>(
      'negated',
      // ignore: petitparser_tools/invalid_pattern
      pattern('^'),
      accept: ['\u{0000}', '\u{ffff}'],
      reject: [],
      message: '[^] expected',
      predicate: const ConstantCharPredicate(true),
    );
    variation<AnyUnicodeCharacterParser>(
      'negated, unicode',
      // ignore: petitparser_tools/invalid_pattern
      pattern('^', unicode: true),
      accept: ['\u{0000}', '\u{10ffff}'],
      reject: [],
      message: '[^] expected',
      predicate: const ConstantCharPredicate(true),
    );
  });
  variation<SingleCharacterParser>(
    'large range',
    pattern('\u2200-\u22ff\u27c0-\u27ef\u2980-\u29ff'),
    accept: ['∉', '⟃', '⦻'],
    reject: ['a', '9', '*'],
    message: '[\u2200-\u22ff\u27c0-\u27ef\u2980-\u29ff] expected',
    whichPredicate: .it()..isA<LookupCharPredicate>(),
  );
  test('invalid range', () {
    // ignore: petitparser_tools/invalid_pattern
    check(() => pattern('c-a')).throwsAssertionError();
  }, skip: !hasAssertionsEnabled());
}
