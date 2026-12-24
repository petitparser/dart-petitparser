import 'package:meta/meta.dart' show useResult;

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../../shared/pragma.dart';

/// Returns a parser that accepts the [string].
///
/// - [message] defines a custom error message.
/// - If [ignoreCase] is `true`, the string is matched in a case-insensitive
///   manner.
///
/// For example, `string('foo')` succeeds and consumes the input string
/// `'foo'`. Fails for any other input.
@useResult
Parser<String> string(
  String string, {
  String? message,
  bool ignoreCase = false,
}) => ignoreCase
    ? StringIgnoreCaseParser(
        string,
        message ?? '"$string" (case-insensitive) expected',
      )
    : StringParser(string, message ?? '"$string" expected');

/// A parser for a literal string.
class StringParser extends Parser<String> {
  /// Constructs a [StringParser] matching [literal] or failing with [message].
  new(this.literal, this.message);

  /// The literal to match.
  final String literal;

  /// Error message to annotate parse failures with.
  final String message;

  @override
  @noBoundsChecks
  Result<String> parseOn(Context context) {
    final buffer = context.buffer;
    final position = context.position;
    if (buffer.startsWith(literal, position)) {
      return context.success(literal, position + literal.length);
    }
    return context.failure(message);
  }

  @override
  @noBoundsChecks
  int fastParseOn(String buffer, int position) =>
      buffer.startsWith(literal, position) ? position + literal.length : -1;

  @override
  StringParser copy() => StringParser(literal, message);

  @override
  bool hasEqualProperties(covariant StringParser other) =>
      super.hasEqualProperties(other) &&
      literal == other.literal &&
      message == other.message;

  @override
  int get equalHash => Object.hash(super.equalHash, literal, message);
}

/// A parser for a literal string, case-insensitive.
class StringIgnoreCaseParser extends StringParser {
  /// Constructs a [StringIgnoreCaseParser] matching `input` case-insensitively.
  new(super.input, super.message);

  @override
  @noBoundsChecks
  Result<String> parseOn(Context context) {
    final buffer = context.buffer;
    final position = context.position;
    if (_matchesAt(buffer, position)) {
      final stop = position + literal.length;
      return context.success(buffer.substring(position, stop), stop);
    }
    return context.failure(message);
  }

  @override
  @noBoundsChecks
  int fastParseOn(String buffer, int position) =>
      _matchesAt(buffer, position) ? position + literal.length : -1;

  @preferInline
  @noBoundsChecks
  bool _matchesAt(String buffer, int position) {
    final length = literal.length;
    if (position + length > buffer.length) return false;
    for (var i = 0; i < length; i++) {
      final a = literal.codeUnitAt(i);
      final b = buffer.codeUnitAt(position + i);
      if (a == b) continue;
      final lower = a | 0x20;
      if (0x61 <= lower && lower <= 0x7a && lower == (b | 0x20)) continue;
      return false;
    }
    return true;
  }

  @override
  StringIgnoreCaseParser copy() => StringIgnoreCaseParser(literal, message);
}
