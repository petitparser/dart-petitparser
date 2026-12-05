import 'package:petitparser/petitparser.dart';
import 'package:petitparser/src/parser/character/predicate/digit.dart';

import '../../utils/assertions.dart';

void main() {
  variation<SingleCharacterParser>(
    'default',
    digit(),
    accept: ['0', '8', '9'],
    reject: ['a', 'X', '\b'],
    message: 'digit expected',
    predicate: const DigitCharPredicate(),
  );
  variation<SingleCharacterParser>(
    'message',
    digit(message: 'number expected'),
    accept: ['1', '2', '3'],
    reject: ['e', '#', '*'],
    message: 'number expected',
    predicate: const DigitCharPredicate(),
  );
}
