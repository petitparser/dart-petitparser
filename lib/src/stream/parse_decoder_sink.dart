import 'dart:convert';

import '../core/context.dart';
import '../core/exception.dart';
import '../core/parser.dart';
import '../core/result.dart';
import 'callbacks.dart';

/// A [StringConversionSinkBase] that decodes chunks of [String] into batches
/// of [R] contiguously.
///
/// Note that parsers succeeding at the end of a non-final chunk (such as
/// greedy unbounded matchers without a closing boundary) emit immediately
/// rather than waiting for subsequent chunks. Tokens that must not split
/// across chunk boundaries should require an explicit closing boundary.
///
/// For example:
///
/// ```dart
/// final items = <String>[];
/// final parser = letter().plus().flatten().trim();
/// final out = ChunkedConversionSink<List<String>>.withCallback(
///   (chunks) => chunks.forEach(items.addAll),
/// );
/// final sink = ParseDecoderSink(parser, out);
/// sink.add('foo bar');
/// sink.close();
/// ```
final class ParseDecoderSink<R> extends StringConversionSinkBase {
  /// Creates a [ParseDecoderSink] that outputs to [sink].
  new(this.parser, this.sink, {this.onMatch, this.onError, this.onClose});

  /// The parser used to produce elements of type [R].
  final Parser<R> parser;

  /// The destination sink for batches of parsed items.
  final Sink<List<R>> sink;

  /// Callback invoked when a match is produced.
  final ParseMatchCallback<R>? onMatch;

  /// Callback invoked when a parse failure occurs.
  final ParseErrorCallback? onError;

  /// Callback invoked when conversion closes cleanly.
  final ParseCloseCallback? onClose;

  String _carry = '';
  int _offset = 0;
  bool _closed = false;

  @override
  void addSlice(String str, int start, int end, bool isLast) {
    if (_closed) return;
    end = RangeError.checkValidRange(start, end, str.length);
    if (isLast) _closed = true;
    if (start < end) {
      _process(str, start, end, isLast);
    } else if (isLast && _carry.isNotEmpty) {
      final carry = _carry;
      _carry = '';
      _process(carry, 0, carry.length, true);
    }
    if (isLast) {
      onClose?.call(position: _offset, buffer: '');
      sink.close();
    }
  }

  void _process(String str, int start, int end, bool isLast) {
    final slice = (start == 0 && end == str.length)
        ? str
        : str.substring(start, end);
    final buffer = _carry.isEmpty ? slice : '$_carry$slice';
    _carry = '';
    List<R>? items;

    var pos = 0;
    var carryStart = buffer.length;
    while (pos < buffer.length) {
      final result = parser.parseOn(Context(buffer, pos));
      if (result is Success<R>) {
        final stop = result.position;
        onMatch?.call(
          result.value,
          start: _offset + pos,
          stop: _offset + stop,
          buffer: buffer,
        );
        (items ??= <R>[]).add(result.value);
        pos = stop > pos ? stop : pos + 1;
      } else if (isLast) {
        if (items != null) {
          sink.add(items);
          items = null;
        }
        _handleFailure(buffer, result as Failure);
        pos++;
      } else {
        carryStart = pos;
        break;
      }
    }

    _carry = carryStart >= buffer.length ? '' : buffer.substring(carryStart);
    _offset += carryStart;

    if (items != null) {
      sink.add(items);
    }
  }

  void _handleFailure(String buffer, Failure failure) {
    final globalFailure = _offset == 0
        ? failure
        : _StreamFailure(buffer, _offset + failure.position, failure.message);
    final onError = this.onError;
    if (onError != null) {
      onError(globalFailure);
    } else {
      throw ParserException(globalFailure);
    }
  }

  @override
  void close() => addSlice('', 0, 0, true);
}

final class _StreamFailure extends Failure {
  const new(super.buffer, super.position, super.message);

  @override
  String toPositionString() => '$position';
}
