import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/word.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    word(),
    accept: ['a', 'z', 'A', 'Z', '0', '9', '_'],
    reject: ['-', '#', '('],
    message: 'letter or digit expected',
    predicate: const WordCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    word(message: 'only word'),
    accept: ['L', 'F', 'R', '7'],
    reject: ['@', ':', '\x00'],
    message: 'only word',
    predicate: const WordCharPredicate(),
  );
}
