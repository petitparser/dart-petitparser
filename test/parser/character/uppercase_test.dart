import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/uppercase.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    uppercase(),
    accept: ['A', 'L', 'R'],
    reject: ['3', 'z', '\t'],
    message: 'uppercase letter expected',
    predicate: const UppercaseCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    uppercase(message: 'only uppercase'),
    accept: ['X', 'Y', 'Z'],
    reject: ['0', '&', '\x00'],
    message: 'only uppercase',
    predicate: const UppercaseCharPredicate(),
  );
}
