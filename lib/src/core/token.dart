import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../parser/misc/newline.dart';
import 'location.dart';
import 'parser.dart';

/// A token represents a parsed part of the input stream.
///
/// The token holds the resulting value of the input, the input buffer,
/// and the start and stop position in the input buffer. It provides many
/// convenience methods to access the state of the token.
@immutable
class Token<R> {
  /// Constructs a token from the parsed value, the input buffer, and the
  /// start and stop position in the input buffer.
  const new(this.value, this.buffer, this.start, this.stop)
    : assert(0 <= start, 'start must be non-negative'),
      assert(start <= stop, 'start must not exceed stop'),
      assert(stop <= buffer.length, 'stop must not exceed buffer length');

  /// The parsed value of the token.
  final R value;

  /// The parsed buffer of the token.
  final String buffer;

  /// The start position of the token in the buffer.
  final int start;

  /// The stop position of the token in the buffer.
  final int stop;

  /// The consumed input of the token.
  String get input => buffer.substring(start, stop);

  /// The length of the token.
  int get length => stop - start;

  /// The 1-based `(line, column)` location of [start] in [buffer].
  ({int line, int column}) get startLocation => buffer.locationAt(start);

  /// The 1-based `(line, column)` location of [stop] in [buffer].
  ({int line, int column}) get stopLocation => buffer.locationAt(stop);

  /// Returns a new token with its [value] transformed by [callback], preserving
  /// [buffer], [start], and [stop].
  @useResult
  Token<S> map<S>(S Function(R value) callback) =>
      Token<S>(callback(value), buffer, start, stop);

  /// The line number of the token.
  @Deprecated('Use `startLocation.line` instead')
  int get line => startLocation.line;

  /// The column number of this token.
  @Deprecated('Use `startLocation.column` instead')
  int get column => startLocation.column;

  @override
  String toString() {
    final (:line, :column) = startLocation;
    return '$runtimeType[$line:$column]: $value';
  }

  @override
  bool operator ==(Object other) =>
      other is Token &&
      value == other.value &&
      start == other.start &&
      stop == other.stop;

  @override
  int get hashCode => Object.hash(value, start, stop);

  /// Combines multiple tokens into a single token with the list of its values.
  ///
  /// ```dart
  /// final t1 = Token('a', 'abc', 0, 1);
  /// final t2 = Token('b', 'abc', 1, 2);
  /// final t3 = Token.join([t1, t2]);
  ///
  /// print(t3.value);  // ['a', 'b']
  /// print(t3.start);  // 0
  /// print(t3.stop);   // 2
  /// ```
  static Token<List<T>> join<T>(Iterable<Token<T>> tokens) {
    final iterator = tokens.iterator;
    if (!iterator.moveNext()) {
      throw ArgumentError.value(tokens, 'tokens', 'Require at least one token');
    }
    final value = <T>[iterator.current.value];
    final buffer = iterator.current.buffer;
    var start = iterator.current.start;
    var stop = iterator.current.stop;
    while (iterator.moveNext()) {
      if (buffer != iterator.current.buffer) {
        throw ArgumentError.value(
          tokens,
          'tokens',
          'Tokens do not use the same buffer',
        );
      }
      value.add(iterator.current.value);
      start = math.min(start, iterator.current.start);
      stop = math.max(stop, iterator.current.stop);
    }
    return Token(value, buffer, start, stop);
  }

  /// Returns a parser that detects newlines platform independently.
  @Deprecated('Use `newline()` from `package:petitparser/parser.dart` instead')
  static Parser<String> newlineParser() => _newlineParser;
  static final _newlineParser = newline();

  /// Converts the [position] index in a [buffer] to a line and column tuple.
  ///
  /// ```dart
  /// const buffer = 'a\nb';
  /// print(Token.lineAndColumnOf(buffer, 0)); // [1, 1]
  /// print(Token.lineAndColumnOf(buffer, 2)); // [2, 1]
  /// ```
  @Deprecated('Use `buffer.locationAt(position)` instead')
  static List<int> lineAndColumnOf(String buffer, int position) {
    final (:line, :column) = buffer.locationAt(position);
    return [line, column];
  }

  /// Returns a human readable string representing the [position] index in a
  /// [buffer].
  ///
  /// ```dart
  /// const buffer = 'a\nb';
  /// print(Token.positionString(buffer, 0)); // 1:1
  /// print(Token.positionString(buffer, 2)); // 2:1
  /// ```
  @Deprecated(
    'Use `Context.toPositionString` or `buffer.locationAt(position)` instead',
  )
  static String positionString(String buffer, int position) {
    final (:line, :column) = buffer.locationAt(position);
    return '$line:$column';
  }
}
