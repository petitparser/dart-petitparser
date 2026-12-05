/// Streaming and iteration infrastructure for contiguous and chunked parsing.
///
/// This library extends parsers beyond single-shot matching to process
/// contiguous sequences of tokens lazily over in-memory strings or
/// incrementally across asynchronous [Stream] chunks:
///
/// - **Lazy in-memory iteration** ([ParseIterable]): pulls contiguous matches
///   on demand from a [String] without materializing all results upfront.
/// - **Asynchronous stream emission**: delivers contiguous matches from a
///   string or chunked `Stream<String>` with optional match, error, and
///   completion hooks.
/// - **Chunked stream conversion** ([ParseDecoder]): adapts any parser into a
///   standard `dart:convert` [Converter] with a rolling carry buffer that
///   reassembles tokens split across chunk boundaries.
///
/// Matches must appear immediately adjacent without unparsed input between
/// them; unmatched input triggers `onError` or throws a [ParserException]. For
/// non-contiguous scanning across in-memory strings, use
/// [MatchesParserExtension.allMatches].
///
/// ### Chunked Stream Contract
///
/// Parsers that succeed at the end of a non-final chunk (such as greedy
/// unbounded matchers without a closing boundary) emit immediately without
/// waiting for subsequent chunks. Tokens that must not split across chunk
/// boundaries should require an explicit closing delimiter or boundary,
/// skipping grammars should avoid bare catch-all fallbacks (such as `any()`)
/// after multi-chunk tokens, and parsers should not terminate with `.end()`.
///
/// @docImport 'dart:convert';
/// @docImport 'src/core/exception.dart';
/// @docImport 'src/matcher/matches.dart';
/// @docImport 'src/stream/parse_decoder.dart';
/// @docImport 'src/stream/parse_iterable.dart';
library;

export 'src/stream/callbacks.dart';
export 'src/stream/parse_decoder.dart';
export 'src/stream/parse_decoder_sink.dart';
export 'src/stream/parse_iterable.dart';
export 'src/stream/stream_extensions.dart';
