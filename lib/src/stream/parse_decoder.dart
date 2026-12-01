import 'dart:convert';

import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'callbacks.dart';
import 'parse_decoder_sink.dart';
import 'parse_iterable.dart';

/// A [Converter] that decodes a [String] or chunked [String] stream into
/// lists of parsed elements of type [R].
///
/// See [ParseIterable] for callback behavior and [ParseDecoderSink] for
/// chunk-boundary behavior.
///
/// For example:
///
/// ```dart
/// final parser = letter().plus().flatten().trim();
/// final decoder = ParseDecoder(parser);
/// print(decoder.convert('foo bar baz')); // ['foo', 'bar', 'baz']
/// ```
@immutable
final class ParseDecoder<R> extends Converter<String, List<R>> {
  /// Creates a [ParseDecoder] using [parser].
  const new(this.parser, {this.onMatch, this.onError, this.onClose});

  /// The parser used to produce elements of type [R].
  final Parser<R> parser;

  /// Callback invoked when a match is produced.
  final ParseMatchCallback<R>? onMatch;

  /// Callback invoked when a parse failure occurs.
  final ParseErrorCallback? onError;

  /// Callback invoked when conversion finishes or closes.
  final ParseCloseCallback? onClose;

  /// Decodes the slice of [input] from [start] to [end] into a [List] of [R].
  @override
  List<R> convert(String input, [int start = 0, int? end]) {
    end = RangeError.checkValidRange(start, end, input.length);
    final target = (start == 0 && end == input.length)
        ? input
        : input.substring(start, end);
    return ParseIterable<R>(
      parser,
      target,
      onMatch: onMatch,
      onError: onError,
      onClose: onClose,
    ).toList();
  }

  @override
  StringConversionSink startChunkedConversion(Sink<List<R>> sink) =>
      ParseDecoderSink<R>(
        parser,
        sink,
        onMatch: onMatch,
        onError: onError,
        onClose: onClose,
      );
}
