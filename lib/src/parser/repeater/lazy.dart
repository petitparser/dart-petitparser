import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import 'greedy.dart';
import 'limited.dart';
import 'possessive.dart';
import 'unbounded.dart';

/// Extension on [Parser] for lazy limited repetition.
extension LazyRepeatingParserExtension<R> on Parser<R> {
  /// Returns a parser that parses the receiver zero or more times until it
  /// reaches a [limit].
  ///
  /// This is a lazy non-blind implementation of the
  /// [PossessiveRepeatingParserExtension.star] operator. The [limit] is not
  /// consumed.
  ///
  /// For example, the parser
  /// `seq3(char('{'), any().starLazy(char('}')), char('}'))` only consumes the
  /// part `'{abc}'` of `'{abc}def}'`.
  ///
  /// See [GreedyRepeatingParserExtension.starGreedy] for the greedy and less
  /// efficient variation of this combinator.
  @useResult
  Parser<List<R>> starLazy(Parser<void> limit) =>
      repeatLazy(limit, 0, unbounded);

  /// Returns a parser that parses the receiver one or more times until it
  /// reaches a [limit].
  ///
  /// This is a lazy non-blind implementation of the
  /// [PossessiveRepeatingParserExtension.plus] operator. The [limit] is not
  /// consumed.
  ///
  /// For example, the parser
  /// `seq3(char('{'), any().plusLazy(char('}')), char('}'))` only consumes the
  /// part `'{abc}'` of `'{abc}def}'`.
  ///
  /// See [GreedyRepeatingParserExtension.plusGreedy] for the greedy and less
  /// efficient variation of this combinator.
  @useResult
  Parser<List<R>> plusLazy(Parser<void> limit) =>
      repeatLazy(limit, 1, unbounded);

  /// Returns a parser that parses the receiver at least [min] and at most [max]
  /// times until it reaches a [limit].
  ///
  /// This is a lazy non-blind implementation of the
  /// [PossessiveRepeatingParserExtension.repeat] operator. The [limit] is not
  /// consumed.
  ///
  /// This is the more generic variation of the [starLazy] and [plusLazy]
  /// combinators.
  @useResult
  Parser<List<R>> repeatLazy(Parser<void> limit, int min, int max) =>
      LazyRepeatingParser<R>(this, limit, min, max);
}

/// A lazy repeating parser, commonly seen in regular expression
/// implementations.
///
/// It limits its consumption to meet the 'limit' condition as early as
/// possible.
class LazyRepeatingParser<R> extends LimitedRepeatingParser<R> {
  /// Constructs a [LazyRepeatingParser] with `parser`, `limit`, `min`, and `max`.
  new(super.parser, super.limit, super.min, super.max);

  @override
  Result<List<R>> parseOn(Context context) {
    var current = context;
    List<R>? elements;
    var count = 0;
    while (count < min) {
      final result = delegate.parseOn(current);
      if (result is Failure) return result;
      assert(
        current.position < result.position,
        '$delegate must always consume',
      );
      (elements ??= <R>[]).add(result.value);
      current = result;
      count++;
    }
    elements ??= <R>[];
    for (;;) {
      final limiter = limit.parseOn(current);
      if (limiter is Failure) {
        if (elements.length >= max) return limiter;
        final result = delegate.parseOn(current);
        if (result is Failure) return limiter;
        assert(
          current.position < result.position,
          '$delegate must always consume',
        );
        elements.add(result.value);
        current = result;
      } else {
        return current.success(elements);
      }
    }
  }

  @override
  int fastParseOn(String buffer, int position) {
    var count = 0;
    var current = position;
    while (count < min) {
      final result = delegate.fastParseOn(buffer, current);
      if (result < 0) return -1;
      assert(current < result, '$delegate must always consume');
      current = result;
      count++;
    }
    for (;;) {
      final limiter = limit.fastParseOn(buffer, current);
      if (limiter < 0) {
        if (count >= max) return -1;
        final result = delegate.fastParseOn(buffer, current);
        if (result < 0) return -1;
        assert(current < result, '$delegate must always consume');
        current = result;
        count++;
      } else {
        return current;
      }
    }
  }

  @override
  LazyRepeatingParser<R> copy() =>
      LazyRepeatingParser<R>(delegate, limit, min, max);
}
