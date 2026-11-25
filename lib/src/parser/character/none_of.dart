import 'package:meta/meta.dart';

import '../../core/parser.dart';
import '../predicate/character.dart';
import 'predicate/constant.dart';
import 'predicate/not.dart';
import 'utils/code.dart';
import 'utils/optimize.dart';

/// Returns a parser that accepts none of the specified characters in [value].
///
/// For example, the parser `noneOf('0123456789')` accepts any non-digit
/// character.
@useResult
Parser<String> noneOf(
  String value, {
  String? message,
  bool ignoreCase = false,
  bool unicode = false,
}) {
  final inner = optimizedString(
    value,
    ignoreCase: ignoreCase,
    unicode: unicode,
  );
  final predicate = inner is ConstantCharPredicate
      ? ConstantCharPredicate(!inner.constant)
      : NotCharPredicate(inner);
  message ??=
      'none of "${toReadableString(value, unicode: unicode)}"'
      '${ignoreCase ? ' (case-insensitive)' : ''} expected';
  return CharacterParser(predicate, message, unicode: unicode);
}
