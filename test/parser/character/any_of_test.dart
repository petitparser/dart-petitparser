import 'dart:typed_data';

import 'package:checks/checks.dart';
import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/ranges.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    anyOf('uncopyrightable'),
    accept: ['c', 'g', 'h', 'i', 'o', 'p', 'r', 't', 'y'],
    reject: ['x', 'z', 'C'],
    message: 'any of "uncopyrightable" expected',
    predicate: LookupCharPredicate(97, 121, Uint32List.fromList([18541015])),
  );
  variation<SingleCharacterParser>(
    'message',
    anyOf('02468', message: 'even digit'),
    accept: ['0', '2', '4', '6', '8'],
    reject: ['1', '3', '5', '7', '9'],
    message: 'even digit',
    predicate: LookupCharPredicate(48, 56, Uint32List.fromList([341])),
  );
  variation<SingleCharacterParser>(
    'ignore-case',
    anyOf('aB0', ignoreCase: true),
    accept: ['a', 'A', 'b', 'B', '0'],
    reject: ['c', '1'],
    message: 'any of "aB0" (case-insensitive) expected',
    predicate: LookupCharPredicate(
      48,
      98,
      Uint32List.fromList([393217, 393216]),
    ),
  );
  variation<SingleCharacterParser>(
    'ignore-case multi-char case mapping',
    anyOf('ßİ', ignoreCase: true),
    accept: ['ß', 'İ'],
    reject: ['S', 's', '\u0307'],
  );
  variation<UnicodeCharacterParser>(
    'unicode',
    anyOf('abc🤔🤐', unicode: true),
    accept: ['a', 'b', 'c', '🤔', '🤐'],
    reject: ['0', 'd', '🙄'],
    message: 'any of "abc🤔🤐" expected',
    whichPredicate: .it()..isA<RangesCharPredicate>(),
  );
}
