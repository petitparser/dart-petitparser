import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/action/continuation.dart';
import '../reflection/transform.dart';

/// Returns a transformed [root] parser that detects redundant re-parsing
/// (backtracking hotspots) by input position.
///
/// Counts how many times each parser is activated and how many distinct input
/// positions it visits. On completion, parsers with duplicate activations at
/// the same position (`duplicateCount > 0`) are passed to [output], ordered by
/// descending [BacktrackFrame.duplicateCount] and then descending
/// [BacktrackFrame.maxHits].
///
/// If [predicate] is provided, only parsers matching the predicate are
/// instrumented and reported.
///
/// For example, calling:
///
/// ```dart
/// final atom = word().plusString();
/// final parser = [
///   seq3(char('a'), atom, char('!')),
///   seq3(char('a'), atom, char('?')),
/// ].toChoiceParser();
/// backtrack(parser).parse('a12?');
/// ```
///
/// outputs duplicate activations at position `1` so shared or un-factored
/// prefixes can be eliminated.
@useResult
Parser<R> backtrack<R>(
  Parser<R> root, {
  void Function(BacktrackFrame frame) output = print,
  bool Function(Parser parser)? predicate,
}) {
  final frames = <_BacktrackFrame>[];
  return transformParser(root, <P>(parser) {
    if (predicate == null || predicate(parser)) {
      final frame = _BacktrackFrame(parser);
      frames.add(frame);
      return parser.callCC((continuation, context) {
        frame.count++;
        frame.hits[context.position] = (frame.hits[context.position] ?? 0) + 1;
        return continuation(context);
      });
    } else {
      return parser;
    }
  }).callCC((continuation, context) {
    for (final frame in frames) {
      frame.reset();
    }
    final result = continuation(context);
    final backtracked =
        <_BacktrackFrame>[
          for (final frame in frames)
            if (frame.duplicateCount > 0) frame..finalize(),
        ]..sort((a, b) {
          final byDuplicates = b.duplicateCount.compareTo(a.duplicateCount);
          return byDuplicates != 0
              ? byDuplicates
              : b.maxHits.compareTo(a.maxHits);
        });
    backtracked.forEach(output);
    return result;
  });
}

/// Encapsulates per-position backtracking statistics recorded by [backtrack].
abstract final class BacktrackFrame {
  const new _();

  /// The parser of this frame.
  Parser get parser;

  /// The total number of times [parser] was activated.
  int get count;

  /// The number of distinct input positions at which [parser] was activated.
  int get uniquePositions;

  /// The number of redundant activations at previously visited positions.
  int get duplicateCount => count - uniquePositions;

  /// The highest activation count at a single input position.
  int get maxHits;

  /// The input position with the highest activation count.
  int get worstPosition;
}

final class _BacktrackFrame extends BacktrackFrame {
  new(this.parser) : super._();

  final hits = <int, int>{};

  @override
  final Parser parser;

  @override
  int count = 0;

  @override
  int get uniquePositions => hits.length;

  @override
  int maxHits = 0;

  @override
  int worstPosition = 0;

  void reset() {
    count = 0;
    hits.clear();
    maxHits = 0;
    worstPosition = 0;
  }

  void finalize() {
    var bestCount = 0;
    var bestPosition = 0;
    for (final MapEntry(key: position, value: hits) in this.hits.entries) {
      if (hits > bestCount) {
        bestCount = hits;
        bestPosition = position;
      }
    }
    maxHits = bestCount;
    worstPosition = bestPosition;
  }

  @override
  String toString() =>
      '$count\t$uniquePositions\t$duplicateCount\t$maxHits@$worstPosition\t$parser';
}
