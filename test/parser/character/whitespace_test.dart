import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/whitespace.dart';

import '../../utils/assertions.dart';

void main() {
  const whitespaceCharCodes = {
    9, 10, 11, 12, 13, 32, 133, 160, 5760, 8192, 8193, 8194, 8195, 8196,
    8197, 8198, 8199, 8200, 8201, 8202, 8232, 8233, 8239, 8287, 12288,
    65279, //
  };
  final accept = [
    for (var c = 0; c <= 0x10000; c++)
      if (whitespaceCharCodes.contains(c)) String.fromCharCode(c),
  ];
  final reject = [
    for (var c = 0; c <= 0x10000; c++)
      if (!whitespaceCharCodes.contains(c)) String.fromCharCode(c),
  ];
  variation<SingleCharacterParser>(
    'default',
    whitespace(),
    accept: accept,
    reject: reject,
    message: 'whitespace expected',
    predicate: const WhitespaceCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    whitespace(message: 'only blanks'),
    accept: [' ', '\t', '\r', '\f', '\r', '\n'],
    reject: ['3', 'z', '#', '0', '&', '\x00'],
    message: 'only blanks',
    predicate: const WhitespaceCharPredicate(),
  );
}
