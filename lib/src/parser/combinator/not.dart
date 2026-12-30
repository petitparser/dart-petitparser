import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../character/any.dart';
import 'delegate.dart';
import 'skip.dart';

/// Extension on [Parser] for negative lookahead and character negation.
extension NotParserExtension<R> on Parser<R> {
  /// Returns a parser (logical not-predicate) that succeeds with the [Failure]
  /// whenever the receiver fails, but never consumes input.
  ///
  /// For example, the parser `seq2(char('_').not(), identifier)` accepts
  /// identifiers that do not start with an underscore character. If the parser
  /// `char('_')` accepts the input, the negation and subsequently the
  /// complete parser fails. Otherwise the parser `identifier` is given the
  /// ability to process the complete identifier.
  @useResult
  Parser<Failure> not({String message = 'success not expected'}) =>
      NotParser(this, message);

  /// Returns a parser that consumes any input token (character), but the
  /// receiver.
  ///
  /// - [message] defines a custom error message.
  /// - If [unicode] is `true`, the consumed character is parsed using full
  ///   unicode character parsing (as opposed to UTF-16 code units).
  ///
  /// For example, the parser `letter().neg()` accepts any input but a letter.
  /// The parser fails for inputs like `'a'` or `'Z'`, but succeeds for
  /// input like `'1'`, `'_'` or `'$'`.
  @useResult
  Parser<String> neg({
    String message = 'input not expected',
    bool unicode = false,
  }) => any(unicode: unicode).skip(before: not(message: message));
}

/// The not-predicate, a parser that succeeds whenever its delegate does not,
/// but consumes no input.
class NotParser<R> extends DelegateParser<R, Failure> {
  /// Constructs a [NotParser] failing with [message] when `delegate` succeeds.
  new(super.delegate, this.message);

  /// Error message to annotate parse failures with.
  final String message;

  @override
  Result<Failure> parseOn(Context context) {
    final result = delegate.parseOn(context);
    if (result is Failure) {
      return context.success(result);
    } else {
      return context.failure(message);
    }
  }

  @override
  int fastParseOn(String buffer, int position) {
    final result = delegate.fastParseOn(buffer, position);
    return result < 0 ? position : -1;
  }

  @override
  String toString() => '${super.toString()}[$message]';

  @override
  NotParser<R> copy() => NotParser<R>(delegate, message);

  @override
  bool hasEqualProperties(NotParser<R> other) =>
      super.hasEqualProperties(other) && message == other.message;

  @override
  int get equalHash => Object.hash(super.equalHash, message);
}
