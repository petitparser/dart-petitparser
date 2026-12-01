import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import '../../shared/types.dart';
import '../combinator/delegate.dart';

/// Extension on [Parser] to filter parsed values with a predicate.
extension WhereParserExtension<R> on Parser<R> {
  /// Returns a parser that evaluates the [predicate] with the successful
  /// parse result.
  ///
  /// If the predicate returns `true` the parser proceeds with the parse result,
  /// otherwise a parse failure is created using the optionally specified
  /// [factory] callback, the provided [message], or otherwise an automatically
  /// created error message.
  ///
  /// The following example parses two characters, but only succeeds if they
  /// are equal:
  ///
  /// ```dart
  /// final inner = any() & any();
  /// final parser = inner.where(
  ///     (value) => value[0] == value[1],
  ///     factory: (context, success) =>
  ///         context.failure('characters do not match'));
  /// parser.parse('aa');   // ==> Success: ['a', 'a']
  /// parser.parse('ab');   // ==> Failure: characters do not match
  /// ```
  @useResult
  Parser<R> where(
    Predicate<R> predicate, {
    String? message,
    FailureFactory<R>? factory,
  }) => WhereParser<R>(this, predicate, factory ?? _defaultFactory(message));
}

/// Callback that constructs a [Failure] result when [WhereParser] rejects a
/// parsed value.
typedef FailureFactory<R> = Result<R> Function(
  Context context,
  Success<R> success,
);

/// A parser that evaluates a predicate on the successful result of its delegate.
class WhereParser<R> extends DelegateParser<R, R> {
  /// Constructs a [WhereParser] checking [predicate] and reporting failures via [factory].
  new(super.parser, this.predicate, this.factory);

  /// Predicate tested against the successful result of [delegate].
  final Predicate<R> predicate;

  /// Factory producing the [Failure] result when [predicate] returns `false`.
  final FailureFactory<R> factory;

  @override
  Result<R> parseOn(Context context) {
    final result = delegate.parseOn(context);
    if (result is Success<R> && !predicate(result.value)) {
      return factory(context, result);
    }
    return result;
  }

  @override
  WhereParser<R> copy() => WhereParser<R>(delegate, predicate, factory);

  @override
  bool hasEqualProperties(WhereParser<R> other) =>
      super.hasEqualProperties(other) &&
      predicate == other.predicate &&
      factory == other.factory;
}

/// Creates a default [FailureFactory] with an optional error [message].
FailureFactory<R> _defaultFactory<R>(String? message) =>
    (context, success) =>
        context.failure(message ?? 'unexpected "${success.value}"');
