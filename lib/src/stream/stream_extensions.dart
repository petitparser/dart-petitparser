import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'callbacks.dart';
import 'parse_decoder.dart';
import 'parse_decoder_sink.dart';
import 'parse_iterable.dart';

/// Extension on [Parser] providing streaming and iteration capabilities.
extension StreamParserExtension<R> on Parser<R> {
  /// Returns a lazy [Iterable] of contiguous parse results of type [R] from
  /// [input].
  ///
  /// See [ParseIterable] for details on callbacks.
  ///
  /// For example:
  ///
  /// ```dart
  /// final parser = letter().plus().flatten().trim();
  /// final tokens = parser.parseIterable('foo bar baz');
  /// print(tokens.toList()); // ['foo', 'bar', 'baz']
  /// ```
  @useResult
  Iterable<R> parseIterable(
    String input, {
    ParseMatchCallback<R>? onMatch,
    ParseErrorCallback? onError,
    ParseCloseCallback? onClose,
  }) => ParseIterable<R>(
    this,
    input,
    onMatch: onMatch,
    onError: onError,
    onClose: onClose,
  );

  /// Returns a progressive asynchronous [Stream] of contiguous parse results of
  /// type [R] from [input].
  ///
  /// See [ParseIterable] for details on callbacks.
  ///
  /// For example:
  ///
  /// ```dart
  /// final parser = letter().plus().flatten().trim();
  /// final stream = parser.parseStream('hello world');
  /// await for (final word in stream) {
  ///   print(word);
  /// }
  /// ```
  @useResult
  Stream<R> parseStream(
    String input, {
    ParseMatchCallback<R>? onMatch,
    ParseErrorCallback? onError,
    ParseCloseCallback? onClose,
  }) => Stream<R>.fromIterable(
    parseIterable(input, onMatch: onMatch, onError: onError, onClose: onClose),
  );

  /// Parses chunks of text from [stream] into a progressive [Stream] of [R].
  ///
  /// See [ParseDecoderSink] for chunk-boundary behavior and callbacks.
  ///
  /// For example:
  ///
  /// ```dart
  /// final parser = seq3(char('<'), word().plus(), char('>')).flatten();
  /// final chunks = Stream.fromIterable(['<al', 'pha><be', 'ta>']);
  /// final results = await parser.parseStreamChunks(chunks).toList();
  /// print(results); // ['<alpha>', '<beta>']
  /// ```
  @useResult
  Stream<R> parseStreamChunks(
    Stream<String> stream, {
    ParseMatchCallback<R>? onMatch,
    ParseErrorCallback? onError,
    ParseCloseCallback? onClose,
  }) => stream
      .transform(
        toConverter(onMatch: onMatch, onError: onError, onClose: onClose),
      )
      .expand((elements) => elements);

  /// Returns a [ParseDecoder] that decodes a [String] into a [List] of [R] or
  /// a chunked [String] stream into [List] batches of [R].
  ///
  /// See [ParseDecoder] for details on callbacks.
  ///
  /// For example:
  ///
  /// ```dart
  /// final parser = letter().plus().flatten().trim();
  /// final converter = parser.toConverter();
  /// print(converter.convert('foo bar')); // ['foo', 'bar']
  /// ```
  @useResult
  ParseDecoder<R> toConverter({
    ParseMatchCallback<R>? onMatch,
    ParseErrorCallback? onError,
    ParseCloseCallback? onClose,
  }) => ParseDecoder<R>(
    this,
    onMatch: onMatch,
    onError: onError,
    onClose: onClose,
  );
}

/// Extension on [Stream<String>] for fluent parser streaming.
extension ParseStreamStringExtension on Stream<String> {
  /// Parses this stream of strings using [parser].
  ///
  /// Delegates to [StreamParserExtension.parseStreamChunks].
  ///
  /// For example:
  ///
  /// ```dart
  /// final parser = letter().plus().flatten().trim();
  /// final stream = Stream.fromIterable(['foo ', 'bar']);
  /// final results = await stream.parseWith(parser).toList();
  /// print(results); // ['foo', 'bar']
  /// ```
  @useResult
  Stream<R> parseWith<R>(
    Parser<R> parser, {
    ParseMatchCallback<R>? onMatch,
    ParseErrorCallback? onError,
    ParseCloseCallback? onClose,
  }) => parser.parseStreamChunks(
    this,
    onMatch: onMatch,
    onError: onError,
    onClose: onClose,
  );
}
