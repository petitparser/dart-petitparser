import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../combinator/delegate.dart';

/// Extension on [Parser] to cast list results.
extension CastListParserExtension<R> on Parser<R> {
  /// Returns a parser that casts itself to `Parser<List<S>>`.
  ///
  /// Assumes this parser to be of type `Parser<List>`.
  ///
  /// For example, the parser `digit().star().castList<String>()` returns a
  /// list of strings.
  @useResult
  Parser<List<S>> castList<S>() => CastListParser<R, S>(this);
}

/// A parser that casts a `Result<List>` to a `Result<List<S>>`.
class CastListParser<R, S> extends DelegateParser<R, List<S>> {
  /// Constructs a [CastListParser] delegating to `delegate`.
  new(super.delegate);

  @override
  Result<List<S>> parseOn(Context context) {
    final result = delegate.parseOn(context);
    if (result is Failure) return result;
    return result.success(List.castFrom(result.value as List));
  }

  @override
  int fastParseOn(String buffer, int position) =>
      delegate.fastParseOn(buffer, position);

  @override
  CastListParser<R, S> copy() => CastListParser<R, S>(delegate);
}
