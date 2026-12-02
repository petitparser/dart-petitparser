import 'package:meta/meta.dart';

import '../../core/parser.dart';
import 'parser_match.dart';
import 'pattern_iterable.dart';

/// A [Pattern] implementation backed by a [Parser].
@immutable
class ParserPattern implements Pattern {
  /// Creates a [Pattern] from a [parser].
  const new(this.parser);

  /// The underlying parser.
  final Parser parser;

  /// Matches this parser against [string] repeatedly.
  ///
  /// If [start] is provided, matching will start at that index. The returned
  /// iterable lazily computes all the non-overlapping matches of the parser on
  /// the string, ordered by start index.
  ///
  /// If the pattern matches the empty string at some point, the next match is
  /// found by starting at the previous match's end plus one.
  @override
  Iterable<ParserMatch> allMatches(String string, [int start = 0]) {
    RangeError.checkValueInInterval(start, 0, string.length, 'start');
    return PatternIterable(this, string, start);
  }

  /// Matches this pattern against the start of [string].
  ///
  /// If [start] is provided, this parser is tested against the string at the
  /// [start] position. That is, a [Match] is returned if the pattern can match
  /// a part of the string starting from position [start].
  ///
  /// Returns `null` if the pattern doesn't match.
  @override
  ParserMatch? matchAsPrefix(String string, [int start = 0]) {
    RangeError.checkValueInInterval(start, 0, string.length, 'start');
    final end = parser.fastParseOn(string, start);
    return end < 0 ? null : ParserMatch(this, string, start, end);
  }
}
