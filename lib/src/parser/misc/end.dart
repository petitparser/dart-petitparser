import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../combinator/skip.dart';

/// Extension on [Parser] to match the end of input.
extension EndOfInputParserExtension<R> on Parser<R> {
  /// Returns a parser that succeeds only if the receiver consumes the complete
  /// input, otherwise returns a failure with the optional [message].
  ///
  /// For example, the parser `letter().end()` succeeds on the input `'a'`
  /// and fails on `'ab'`. In contrast the parser `letter()` alone would
  /// succeed on both inputs, but not consume everything for the second input.
  @useResult
  Parser<R> end({String message = 'end of input expected'}) =>
      skip(after: endOfInput(message: message));
}

/// Returns a parser that succeeds at the end of input.
@useResult
Parser<void> endOfInput({String message = 'end of input expected'}) =>
    EndOfInputParser(message);

/// A parser that succeeds at the end of input.
class EndOfInputParser extends Parser<void> {
  /// Constructs an [EndOfInputParser] failing with [message].
  new(this.message);

  /// Error message to annotate parse failures with.
  final String message;

  @override
  Result<void> parseOn(Context context) =>
      context.position < context.buffer.length
      ? context.failure(message)
      : context.success(null);

  @override
  int fastParseOn(String buffer, int position) =>
      position < buffer.length ? -1 : position;

  @override
  String toString() => '${super.toString()}[$message]';

  @override
  EndOfInputParser copy() => EndOfInputParser(message);

  @override
  bool hasEqualProperties(EndOfInputParser other) =>
      super.hasEqualProperties(other) && message == other.message;

  @override
  int get equalHash => Object.hash(super.equalHash, message);
}
