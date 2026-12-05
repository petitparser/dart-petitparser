/// Validation, occurrence scanning, and [Pattern] interoperability for parsers.
///
/// This library adapts any [Parser] to common Dart string-processing workflows
/// without manually handling [Result] objects:
///
/// - **Validation**: fast, allocation-free conformance checks via
///   [AcceptParserExtension.accept].
/// - **Non-contiguous extraction**: lazy scanning across arbitrary text via
///   [MatchesParserExtension.allMatches], skipping unmatched characters to
///   yield non-overlapping or overlapping matches.
/// - **Standard library integration**: adapting parsers into Dart [Pattern]
///   instances via [PatternParserExtension.toPattern] for use with
///   [String.split], [String.replaceAll], [String.replaceAllMapped], and
///   [String.contains].
///
/// For contiguous tokenization or chunked asynchronous streams, use
/// `package:petitparser/stream.dart` instead.
///
/// @docImport 'src/core/parser.dart';
/// @docImport 'src/core/result.dart';
/// @docImport 'src/matcher/accept.dart';
/// @docImport 'src/matcher/matches.dart';
/// @docImport 'src/matcher/pattern.dart';
library;

export 'src/matcher/accept.dart';
export 'src/matcher/matches.dart';
export 'src/matcher/pattern.dart';
