import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/letter.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    letter(),
    accept: ['a', 'X', 'n'],
    reject: ['6', '#', '\n'],
    message: 'letter expected',
    predicate: const LetterCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    letter(message: 'word constituent'),
    accept: ['y', 'Z', 'R'],
    reject: ['0', '&', '^'],
    message: 'word constituent',
    predicate: const LetterCharPredicate(),
  );
}
