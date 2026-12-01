/// Streaming and iteration infrastructure for PetitParser.
///
/// This library provides tools for contiguous, lazy, and chunked parsing
/// over in-memory [String] data and asynchronous [Stream] sources:
///
/// - [ParseIterable] and [ParseIterator]: Lazily parse contiguous matches from
///   an in-memory string.
/// - [StreamParserExtension.parseIterable]: Constructs a [ParseIterable]
///   directly from a parser.
/// - [StreamParserExtension.parseStream]: Emits parsed matches from an
///   in-memory string as an asynchronous [Stream].
/// - [StreamParserExtension.parseStreamChunks] and
///   [ParseStreamStringExtension.parseWith]: Transform a chunked [Stream] of
///   [String] into parsed elements across chunk boundaries.
/// - [ParseDecoder] and [ParseDecoderSink]: Standard [Converter] and
///   [StringConversionSinkBase] for chunked stream conversion.
/// - [ParseMatchCallback], [ParseErrorCallback], and [ParseCloseCallback]:
///   Callback types for observing matches, errors, and completion.
///
/// Matches must appear immediately adjacent without unparsed input between
/// them; unmatched input triggers `onError` or throws a `ParserException`. For
/// non-contiguous scanning across in-memory strings, use `Parser.allMatches`.
///
/// ### Chunked Stream Contract
///
/// Parsers that succeed at the end of a non-final chunk (such as greedy
/// unbounded matchers without a closing boundary) emit immediately without
/// waiting for subsequent chunks. Tokens that must not split across chunk
/// boundaries should require an explicit closing delimiter or boundary,
/// skipping grammars should avoid bare catch-all fallbacks (such as `any()`)
/// after multi-chunk tokens, and parsers should not terminate with `.end()`.
library;

import 'dart:convert';

import 'src/stream/callbacks.dart';
import 'src/stream/parse_decoder.dart';
import 'src/stream/parse_decoder_sink.dart';
import 'src/stream/parse_iterable.dart';
import 'src/stream/stream_extensions.dart';

export 'src/stream/callbacks.dart';
export 'src/stream/parse_decoder.dart';
export 'src/stream/parse_decoder_sink.dart';
export 'src/stream/parse_iterable.dart';
export 'src/stream/stream_extensions.dart';
