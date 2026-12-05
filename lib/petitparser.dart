/// Core library of PetitParser, a dynamic parser combinator framework.
///
/// Import `package:petitparser/petitparser.dart` as the primary entry point for
/// building and running parsers. It re-exports the core execution model,
/// standard primitives and combinators, declarative grammar definitions,
/// expression builders, and string matching helpers (`core`, `parser`,
/// `definition`, `expression`, and `matcher`).
///
/// PetitParser models scannerless parsing expression grammars (PEGs) directly
/// as composable, strongly typed Dart objects without external code
/// generation. Grammars combine lexical matching, syntax structure, and inline
/// value transformation in a single pass.
///
/// Specialized capabilities live in separate libraries that can be imported
/// alongside this one when needed:
///
/// - `package:petitparser/debug.dart` for tracing, profiling, backtracking
///   detection, progress visualization, and farthest-failure diagnostics.
/// - `package:petitparser/indent.dart` for indentation-sensitive languages.
/// - `package:petitparser/reflection.dart` for static analysis, linting,
///   graph transformation, and optimization.
/// - `package:petitparser/stream.dart` for lazy contiguous iteration and
///   chunked asynchronous stream parsing.
library;

export 'core.dart';
export 'definition.dart';
export 'expression.dart';
export 'matcher.dart';
export 'parser.dart';
