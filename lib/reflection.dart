/// Static analysis, linting, transformation, and optimization of parser
/// graphs.
///
/// Because every PetitParser grammar is a live, potentially cyclic object
/// graph of [Parser] nodes, grammars can be inspected, validated, rewritten,
/// and optimized programmatically at runtime or in unit tests:
///
/// - **Traversal** ([allParser]): depth-first iteration over all reachable
///   parsers in a graph.
/// - **Static analysis** ([Analyzer], [ParserPath]): computes nullability,
///   FIRST/FOLLOW sets, left-recursion cycle sets, reachable children, and
///   paths between productions.
/// - **Linting** ([linter]): checks for structural defects such as left
///   recursion, unresolved placeholders, nullable repeaters, unreachable or
///   overlapping choices, and unoptimized patterns.
/// - **Transformation** ([transformParser]): clones and rewrites cyclic parser
///   graphs while preserving node sharing and cycles.
/// - **Optimization** ([optimize]): applies semantics-preserving graph
///   rewrites such as flattening choices, eliminating redundant delegates,
///   deduplicating identical parsers, and specializing character repeaters.
///
/// @docImport 'src/core/parser.dart';
/// @docImport 'src/reflection/analyzer.dart';
/// @docImport 'src/reflection/iterable.dart';
/// @docImport 'src/reflection/linter.dart';
/// @docImport 'src/reflection/optimize.dart';
/// @docImport 'src/reflection/path.dart';
/// @docImport 'src/reflection/transform.dart';
library;

export 'src/reflection/analyzer.dart';
export 'src/reflection/iterable.dart';
export 'src/reflection/linter.dart';
export 'src/reflection/optimize.dart';
export 'src/reflection/path.dart';
export 'src/reflection/transform.dart';
