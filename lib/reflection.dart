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
///   recursion, unresolved placeholders, nullable repeaters, nullable limits
///   and lookahead predicates, unreachable or shadowed choices, and unoptimized
///   patterns.
/// - **Transformation** ([transformParser]): clones and rewrites cyclic parser
///   graphs while preserving node sharing and cycles.
/// - **Optimization** ([optimize]): iteratively applies semantics-preserving
///   graph rewrites to a fixpoint, such as flattening and pruning choices,
///   merging character choices and string sequences, eliminating redundant
///   delegates and flatten wrappers, simplifying combinators, deduplicating
///   identical parsers, and specializing character repeaters.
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
export 'src/reflection/linter/character_repeater.dart';
export 'src/reflection/linter/duplicate_parser.dart';
export 'src/reflection/linter/left_recursion.dart';
export 'src/reflection/linter/nested_choice.dart';
export 'src/reflection/linter/nullable_limit.dart';
export 'src/reflection/linter/nullable_lookahead.dart';
export 'src/reflection/linter/nullable_repeater.dart';
export 'src/reflection/linter/overlapping_choice.dart';
export 'src/reflection/linter/repeated_choice.dart';
export 'src/reflection/linter/shadowed_choice.dart';
export 'src/reflection/linter/unmerged_character_choice.dart';
export 'src/reflection/linter/unnecessary_flatten.dart';
export 'src/reflection/linter/unnecessary_resolvable.dart';
export 'src/reflection/linter/unoptimized_flatten.dart';
export 'src/reflection/linter/unreachable_choice.dart';
export 'src/reflection/linter/unreachable_optional.dart';
export 'src/reflection/linter/unresolved_settable.dart';
export 'src/reflection/linter/unused_result.dart';
export 'src/reflection/optimize.dart';
export 'src/reflection/optimizer/character_repeater.dart';
export 'src/reflection/optimizer/flatten_choice.dart';
export 'src/reflection/optimizer/merge_character_choice.dart';
export 'src/reflection/optimizer/merge_string_sequence.dart';
export 'src/reflection/optimizer/prune_choice.dart';
export 'src/reflection/optimizer/remove_delegate.dart';
export 'src/reflection/optimizer/remove_duplicate.dart';
export 'src/reflection/optimizer/remove_unnecessary_flatten.dart';
export 'src/reflection/optimizer/simplify_combinators.dart';
export 'src/reflection/path.dart';
export 'src/reflection/transform.dart';
