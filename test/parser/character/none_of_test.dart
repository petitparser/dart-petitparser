import 'dart:typed_data';

import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';
import 'package:petitparser/src/parser/character/predicate/lookup.dart';
import 'package:petitparser/src/parser/character/predicate/not.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    noneOf('uncopyrightable'),
    accept: ['x', 'z'],
    reject: ['c', 'g', 'h', 'i', 'o', 'p', 'r', 't', 'y'],
    message: 'none of "uncopyrightable" expected',
    predicate: NotCharPredicate(
      LookupCharPredicate(97, 121, Uint32List.fromList([18541015])),
    ),
  );
  variation<SingleCharacterParser>(
    'message',
    noneOf('02468', message: 'no even digit'),
    accept: ['1', '3', '5', '7', '9'],
    reject: ['0', '2', '4', '6', '8'],
    message: 'no even digit',
    predicate: NotCharPredicate(
      LookupCharPredicate(48, 56, Uint32List.fromList([341])),
    ),
  );
  variation<SingleCharacterParser>(
    'ignore-case',
    noneOf('aB0', ignoreCase: true),
    accept: ['c', 'C', 'x', '1'],
    reject: ['a', 'A', 'b', 'B', '0'],
    message: 'none of "aB0" (case-insensitive) expected',
    predicate: NotCharPredicate(
      LookupCharPredicate(48, 98, Uint32List.fromList([393217, 393216])),
    ),
  );
  variation<SingleCharacterParser>(
    'ignore-case multi-char case mapping',
    noneOf('ß', ignoreCase: true),
    accept: ['S', 's', 'a'],
    reject: ['ß'],
  );
  variation<UnicodeCharacterParser>(
    'unicode',
    noneOf('abc🤔🤐', unicode: true),
    accept: ['0', 'd', '🙄'],
    reject: ['a', 'b', 'c', '🤔', '🤐'],
    message: 'none of "abc🤔🤐" expected',
  );
  variation<AnySingleCharacterParser>(
    'empty',
    noneOf(''),
    accept: ['a', '0', '\x00'],
    message: 'none of "" expected',
    predicate: ConstantCharPredicate.any,
  );
  variation<AnyUnicodeCharacterParser>(
    'empty, unicode',
    noneOf('', unicode: true),
    accept: ['a', '🙄'],
    message: 'none of "" expected',
    predicate: ConstantCharPredicate.any,
  );
}
