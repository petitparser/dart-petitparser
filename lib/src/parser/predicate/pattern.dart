import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';

/// A parser that uses a [Pattern] matcher for parsing.
///
/// This parser wraps [Pattern.matchAsPrefix] in a [Parser]. This works for
/// any implementation of [Pattern], but can lead to very inefficient parsers
/// when not used carefully.
class PatternParser extends Parser<Match> {
  /// Constructs a [PatternParser] matching [pattern] or failing with [message].
  new(this.pattern, this.message);

  /// The [Pattern] matcher this parser uses.
  final Pattern pattern;

  /// Error message to annotate parse failures with.
  final String message;

  @override
  Result<Match> parseOn(Context context) {
    final result = pattern.matchAsPrefix(context.buffer, context.position);
    if (result == null) return context.failure(message);
    return context.success(result, result.end);
  }

  @override
  int fastParseOn(String buffer, int position) {
    final result = pattern.matchAsPrefix(buffer, position);
    return result == null ? -1 : result.end;
  }

  @override
  String toString() => '${super.toString()}[$message]';

  @override
  PatternParser copy() => PatternParser(pattern, message);

  @override
  bool hasEqualProperties(PatternParser other) =>
      super.hasEqualProperties(other) &&
      pattern == other.pattern &&
      message == other.message;

  @override
  int get equalHash => Object.hash(super.equalHash, pattern, message);
}
