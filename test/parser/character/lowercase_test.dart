import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/lowercase.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    lowercase(),
    accept: ['a', 'l', 'r'],
    reject: ['3', 'Z', '\t'],
    message: 'lowercase letter expected',
    predicate: const LowercaseCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    lowercase(message: 'lowercase only'),
    accept: ['x', 'y', 'z'],
    reject: ['0', '&', '\x00'],
    message: 'lowercase only',
    predicate: const LowercaseCharPredicate(),
  );
}
