import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'matches/matches_iterable.dart';

/// Extension on [Parser] providing match extraction.
extension MatchesParserExtension<T> on Parser<T> {
  /// Returns a _lazy iterable_ over all non-overlapping successful parse
  /// results of type [T] over the provided [input].
  ///
  /// If [start] is provided, parsing will start at that index.
  ///
  /// If [overlapping] is set to `true`, the parsing is attempted at each input
  /// position and does not skip over previous matches.
  ///
  /// For example, with the parser
  ///
  /// ```dart
  /// final parser = letter().plus().flatten();
  /// ```
  ///
  /// `parser.allMatches('abc de')` results in the iterable `['abc', 'de']`; and
  /// `parser.allMatches('abc de', overlapping: true)` results in the iterable
  /// `['abc', 'bc', 'c', 'de', 'e']`.
  @useResult
  Iterable<T> allMatches(
    String input, {
    int start = 0,
    bool overlapping = false,
  }) {
    RangeError.checkValueInInterval(start, 0, input.length, 'start');
    return MatchesIterable<T>(this, input, start, overlapping);
  }
}
