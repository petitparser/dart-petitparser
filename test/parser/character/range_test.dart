import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/range.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    range('e', 'o'),
    accept: ['e', 'i', 'o'],
    reject: ['p', 'd', '9'],
    message: '[e-o] expected',
    predicate: const RangeCharPredicate(101, 111),
  );
  variation<SingleCharacterParser>(
    'message',
    range('x', 'z', message: 'variable expected'),
    accept: ['x', 'y', 'z'],
    reject: ['p', 'd', '9'],
    message: 'variable expected',
    predicate: const RangeCharPredicate(120, 122),
  );
  variation<UnicodeCharacterParser>(
    'unicode',
    range('😁', '😄', unicode: true),
    accept: ['😁', '😃', '😄'],
    reject: ['😀', '😅', '9'],
    message: '[😁-😄] expected',
    predicate: const RangeCharPredicate(128513, 128516),
  );
  variation<SingleCharacterParser>(
    'ignore-case',
    range('b', 'd', ignoreCase: true),
    accept: ['b', 'c', 'd', 'B', 'C', 'D'],
    reject: ['a', 'A', 'e', 'E', '1'],
    message: '[b-d] (case-insensitive) expected',
    whichPredicate: .it()..isA<LookupCharPredicate>(),
  );
  variation<UnicodeCharacterParser>(
    'unicode, ignore-case',
    range('а', 'в', ignoreCase: true, unicode: true),
    accept: ['а', 'б', 'в', 'А', 'Б', 'В'],
    reject: ['г', 'Г', 'a', 'A'],
    message: '[а-в] (case-insensitive) expected',
    whichPredicate: .it()..isA<LookupCharPredicate>(),
  );
  test('invalid range', () {
    // ignore: petitparser_tools/invalid_pattern
    check(() => range('o', 'e')).throwsAssertionError();
  }, skip: !hasAssertionsEnabled());
  test('invalid character', () {
    // ignore: petitparser_tools/invalid_pattern
    check(() => range('😃', '😍')).throwsAssertionError();
  }, skip: !hasAssertionsEnabled());
}
