import 'package:meta/meta.dart';

import '../core/context.dart';
import '../core/exception.dart';
import '../core/parser.dart';
import '../core/result.dart';
import 'callbacks.dart';

/// An [Iterable] that parses contiguous results of type [R] from an input
/// [String].
///
/// Matches must be immediately adjacent; unmatched input triggers [onError] or
/// throws a [ParserException]. On failure, iteration advances by one character
/// so callers can recover via [onError] or by catching [ParserException] around
/// [Iterator.moveNext].
///
/// For example:
///
/// ```dart
/// final parser = letter().plus().flatten().trim();
/// final iterable = ParseIterable(parser, 'foo bar baz');
/// print(iterable.toList()); // ['foo', 'bar', 'baz']
/// ```
@immutable
final class ParseIterable<R> extends Iterable<R> {
  /// Creates a [ParseIterable] on [input] using [parser].
  const new(
    this.parser,
    this.input, {
    this.onMatch,
    this.onError,
    this.onClose,
  });

  /// The parser used to produce elements of type [R].
  final Parser<R> parser;

  /// The input string to parse.
  final String input;

  /// Callback invoked when a match is produced.
  final ParseMatchCallback<R>? onMatch;

  /// Callback invoked when a parse failure occurs.
  final ParseErrorCallback? onError;

  /// Callback invoked when iteration finishes or closes.
  final ParseCloseCallback? onClose;

  @override
  Iterator<R> get iterator => ParseIterator<R>(
    parser,
    input,
    onMatch: onMatch,
    onError: onError,
    onClose: onClose,
  );
}

/// An [Iterator] that parses contiguous results of type [R] from an input
/// [String].
///
/// See [ParseIterable] for callback behavior.
final class ParseIterator<R> implements Iterator<R> {
  /// Creates a [ParseIterator] on [input] using [parser].
  new(this.parser, this.input, {this.onMatch, this.onError, this.onClose});

  /// The parser used to produce elements of type [R].
  final Parser<R> parser;

  /// The input string to parse.
  final String input;

  /// Callback invoked when a match is produced.
  final ParseMatchCallback<R>? onMatch;

  /// Callback invoked when a parse failure occurs.
  final ParseErrorCallback? onError;

  /// Callback invoked when iteration finishes or closes.
  final ParseCloseCallback? onClose;

  int _position = 0;
  bool _closed = false;
  late R _current;

  @override
  R get current => _current;

  @override
  bool moveNext() {
    if (_closed) return false;
    while (_position < input.length) {
      final start = _position;
      final result = parser.parseOn(Context(input, start));
      if (result is Success<R>) {
        final stop = result.position;
        _current = result.value;
        _position = stop > start ? stop : start + 1;
        onMatch?.call(result.value, start: start, stop: stop, buffer: input);
        return true;
      }
      _position++;
      final onError = this.onError;
      if (onError != null) {
        onError(result as Failure);
      } else {
        throw ParserException(result as Failure);
      }
    }
    _closed = true;
    onClose?.call(position: _position, buffer: input);
    return false;
  }
}
