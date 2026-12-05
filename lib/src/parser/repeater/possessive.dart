import 'package:meta/meta.dart';

import '../../core/context.dart';
import '../../core/parser.dart';
import '../../core/result.dart';
import 'repeating.dart';
import 'unbounded.dart';

/// Extension on [Parser] for possessive repetition combinators.
extension PossessiveRepeatingParserExtension<R> on Parser<R> {
  /// Returns a parser that accepts the receiver zero or more times.
  ///
  /// The resulting parser returns a list of the parse results of the receiver.
  ///
  /// This is a greedy and blind implementation that tries to consume as much
  /// input as possible and that does not consider what comes afterwards.
  ///
  /// For example, the parser `letter().star()` accepts the empty string or
  /// any sequence of letters and returns a possibly empty list of the parsed
  /// letters.
  @useResult
  Parser<List<R>> star() => repeat(0, unbounded);

  /// Returns a parser that accepts the receiver one or more times.
  ///
  /// The resulting parser returns a list of the parse results of the receiver.
  ///
  /// This is a greedy and blind implementation that tries to consume as much
  /// input as possible and that does not consider what comes afterwards.
  ///
  /// For example, the parser `letter().plus()` accepts any sequence of
  /// letters and returns a list of the parsed letters.
  @useResult
  Parser<List<R>> plus() => repeat(1, unbounded);

  /// Returns a parser that accepts the receiver exactly [count] times.
  ///
  /// The resulting parser returns a list of the parse results of the receiver.
  ///
  /// This is a greedy and blind implementation that tries to consume as much
  /// input as possible and that does not consider what comes afterwards.
  ///
  /// For example, the parser `letter().times(2)` accepts two letters and
  /// returns a list of the two parsed letters.
  @useResult
  Parser<List<R>> times(int count) => repeat(count, count);

  /// Returns a parser that accepts the receiver between [min] and [max] times.
  ///
  /// The resulting parser returns a list of the parse results of the receiver.
  ///
  /// This is a greedy and blind implementation that tries to consume as much
  /// input as possible and that does not consider what comes afterwards.
  ///
  /// For example, the parser `letter().repeat(2, 4)` accepts a sequence of
  /// two, three, or four letters and returns the accepted letters as a list.
  @useResult
  Parser<List<R>> repeat(int min, [int? max]) =>
      PossessiveRepeatingParser<R>(this, min, max ?? min);
}

/// A greedy parser that repeatedly parses between 'min' and 'max' instances of
/// its delegate.
class PossessiveRepeatingParser<R> extends RepeatingParser<R, List<R>> {
  /// Constructs a [PossessiveRepeatingParser] with `parser`, `min`, and `max`.
  new(super.parser, super.min, super.max);

  @override
  Result<List<R>> parseOn(Context context) {
    List<R>? elements;
    var current = context;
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
    while (elements.length < max) {
      final result = delegate.parseOn(current);
      if (result is Failure) break;
      assert(
        current.position < result.position,
        '$delegate must always consume',
      );
      elements.add(result.value);
      current = result;
    }
    return current.success(elements);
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
    while (count < max) {
      final result = delegate.fastParseOn(buffer, current);
      if (result < 0) break;
      assert(current < result, '$delegate must always consume');
      current = result;
      count++;
    }
    return current;
  }

  @override
  PossessiveRepeatingParser<R> copy() =>
      PossessiveRepeatingParser<R>(delegate, min, max);
}
