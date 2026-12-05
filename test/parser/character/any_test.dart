import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/constant.dart';

import '../../utils/assertions.dart';

void main() {
  variation<AnySingleCharacterParser>(
    'default',
    any(),
    accept: ['a', 'z', '9', '\u3211'],
    message: 'input expected',
    predicate: const ConstantCharPredicate(true),
  );
  variation<AnySingleCharacterParser>(
    'message',
    any(message: 'something expected'),
    accept: ['a', 'z', '9', '\u3211'],
    message: 'something expected',
    predicate: const ConstantCharPredicate(true),
  );
  variation<AnyUnicodeCharacterParser>(
    'unicode',
    any(unicode: true),
    accept: ['a', 'b', 'c', '🤔', '🤐'],
    message: 'input expected',
    predicate: const ConstantCharPredicate(true),
  );
}
