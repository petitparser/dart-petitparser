import 'dart:typed_data';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/char.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:test/scaffolding.dart';

import '../../utils/assertions.dart';
import '../../utils/checks.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    char('y'),
    accept: ['y'],
    reject: ['x', '%', '\r', 'Y'],
    message: '"y" expected',
    predicate: const SingleCharPredicate(121),
  );
  variation<SingleCharacterParser>(
    'message',
    char('y', message: 'lowercase y'),
    accept: ['y'],
    reject: ['x', '5', '\x00'],
    message: 'lowercase y',
    predicate: const SingleCharPredicate(121),
  );
  variation<SingleCharacterParser>(
    'ignore-case',
    char('y', ignoreCase: true),
    accept: ['y', 'Y'],
    reject: ['x', 'z', 'X', 'Z'],
    message: '"y" (case-insensitive) expected',
    predicate: LookupCharPredicate(89, 121, Uint32List.fromList([1, 1])),
  );
  variation<SingleCharacterParser>(
    'ignore-case multi-char case mapping',
    char('ß', ignoreCase: true),
    accept: ['ß'],
    reject: ['S', 's'],
  );
  variation<UnicodeCharacterParser>(
    'unicode',
    char('🙄', unicode: true),
    accept: ['🙄'],
    reject: ['🤐', '🤔', 'a', '0'],
    message: '"🙄" expected',
    predicate: const SingleCharPredicate(128580),
  );
  test('invalid character', () {
    // ignore: petitparser_tools/invalid_pattern
    check(() => char('ab')).throwsAssertionError();
    // ignore: petitparser_tools/invalid_pattern
    check(() => char('🙄')).throwsAssertionError();
  }, skip: !hasAssertionsEnabled());
}
