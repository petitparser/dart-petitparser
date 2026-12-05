/// Precedence-climbing builder for expression grammars.
///
/// [ExpressionBuilder] compiles stratified, left-recursion-free expression
/// parsers from declarative primitives, delimited wrappers, and
/// descending-precedence operator tiers configured through [ExpressionGroup].
///
/// Wrappers and primitives form the atomic layer; groups bind from highest to
/// lowest precedence, with intra-group precedence ordered as prefix, postfix,
/// right-associative infix, left-associative infix, and optional fallback.
/// Lower-precedence prefix operators remain accepted on the right-hand side of
/// tighter infix operators (such as `2 ^ -3`).
///
/// Nested constructs—such as calls, indexing, collection literals, and ternary
/// conditionals—embed [ExpressionBuilder.loopback] inside delimited operators
/// or primitives. Each build call produces an independent, directly wired
/// parser graph with no indirection nodes.
///
/// @docImport 'src/expression/builder.dart';
/// @docImport 'src/expression/group.dart';
library;

export 'src/expression/builder.dart';
export 'src/expression/group.dart';
