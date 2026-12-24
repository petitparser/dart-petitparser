import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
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
  /// final inner = seq2(any(), any());
  /// final parser = inner.where(
  ///   (value) => value.$1 == value.$2,
  ///   factory: (context, success) =>
  ///       context.failure('characters do not match'),
  /// );
  /// parser.parse('aa'); // ==> Success: ('a', 'a')
  /// parser.parse('ab'); // ==> Failure: characters do not match
  /// ```
  @useResult
  Parser<R> where(
    bool Function(R value) predicate, {
    String? message,
    FailureFactory<R>? factory,
  }) => factory != null
      ? WhereParser<R>(this, predicate, factory)
      : message != null
      ? WhereParser<R>._withMessage(this, predicate, message)
      : WhereParser<R>(this, predicate, _defaultFailure);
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
  new(super.parser, this.predicate, this.factory) : _message = null;

  new _withMessage(super.parser, this.predicate, String message)
    : _message = message,
      factory = _defaultFactory<R>(message);

  /// Predicate tested against the successful result of [delegate].
  final bool Function(R value) predicate;

  /// Factory producing the [Failure] result when [predicate] returns `false`.
  final FailureFactory<R> factory;

  final String? _message;

  @override
  Result<R> parseOn(Context context) {
    final result = delegate.parseOn(context);
    if (result is Success<R> && !predicate(result.value)) {
      return factory(context, result);
    }
    return result;
  }

  @override
  WhereParser<R> copy() => _message != null
      ? WhereParser<R>._withMessage(delegate, predicate, _message)
      : WhereParser<R>(delegate, predicate, factory);

  @override
  bool hasEqualProperties(WhereParser<R> other) =>
      super.hasEqualProperties(other) &&
      predicate == other.predicate &&
      (_message != null
          ? _message == other._message
          : other._message == null && factory == other.factory);

  @override
  int get equalHash =>
      Object.hash(super.equalHash, predicate, _message ?? factory);
}

Failure _defaultFailure(Context context, Success<dynamic> success) =>
    context.failure('unexpected "${success.value}"');

// Creates a `FailureFactory` with a custom error `message`.
FailureFactory<R> _defaultFactory<R>(String message) =>
    (context, success) => context.failure(message);
