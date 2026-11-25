import 'package:meta/meta.dart';

import '../../core/parser.dart';
import '../predicate/character.dart';
import 'predicate/range.dart';
import 'utils/code.dart';
import 'utils/optimize.dart';

/// Returns a parser that accepts any character in the range
/// between [start] and [stop].
///
/// - [message] defines a custom error message.
/// - If [ignoreCase] is `true`, the range is matched in a case-insensitive
///   manner.
/// - If [unicode] is `true`, the character is matched using full unicode
///   character parsing (as opposed to UTF-16 code units).
///
/// For example, the parser `range('a', 'z')` accepts any lowercase letter.
@useResult
Parser<String> range(
  String start,
  String stop, {
  String? message,
  bool ignoreCase = false,
  bool unicode = false,
}) {
  final rangePredicate = RangeCharPredicate(
    toCharCode(start, unicode: unicode),
    toCharCode(stop, unicode: unicode),
  );
  final predicate = ignoreCase
      ? optimizedRanges(
          expandCaseRanges([rangePredicate], unicode: unicode),
          unicode: unicode,
        )
      : rangePredicate;
  message ??=
      '[${toReadableString(start, unicode: unicode)}-'
      '${toReadableString(stop, unicode: unicode)}]'
      '${ignoreCase ? ' (case-insensitive)' : ''} expected';
  return CharacterParser(predicate, message, unicode: unicode);
}
