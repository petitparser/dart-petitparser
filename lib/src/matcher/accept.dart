import '../core/parser.dart';

/// Extension on [Parser] providing acceptance testing.
extension AcceptParserExtension<R> on Parser<R> {
  /// Tests if the [input] can be successfully parsed.
  ///
  /// For example, `letter().plus().accept('abc')` returns `true`, and
  /// `letter().plus().accept('123')` returns `false`.
  bool accept(String input, {int start = 0}) {
    RangeError.checkValueInInterval(start, 0, input.length, 'start');
    return fastParseOn(input, start) >= 0;
  }
}
