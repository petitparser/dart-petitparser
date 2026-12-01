import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../combinator/delegate.dart';

/// Extension on [Parser] to cast its result type.
extension CastParserExtension<R> on Parser<R> {
  /// Returns a parser that casts itself to `Parser<S>`.
  ///
  /// For example, the parser `digit().map(int.parse).cast<num>()` returns the
  /// integer value of the parsed digit as a [num].
  @useResult
  Parser<S> cast<S>() => CastParser<R, S>(this);
}

/// A parser that casts a [Result] to a `Result<S>`.
class CastParser<R, S> extends DelegateParser<R, S> {
  /// Constructs a [CastParser] delegating to `delegate`.
  new(super.delegate);

  @override
  Result<S> parseOn(Context context) {
    final result = delegate.parseOn(context);
    if (result is Failure) return result;
    return result.success(result.value as S);
  }

  @override
  int fastParseOn(String buffer, int position) =>
      delegate.fastParseOn(buffer, position);

  @override
  CastParser<R, S> copy() => CastParser<R, S>(delegate);
}
