/// Declarative grammar definitions for complex and mutually recursive
/// languages.
///
/// While small syntaxes can be composed directly from standalone combinators,
/// larger languages benefit from organizing productions as strongly typed
/// methods on a [GrammarDefinition] subclass. Productions link to one another
/// symbolically through lazy references—including parameterized rule
/// templates—without manually wiring placeholders.
///
/// Calling [GrammarDefinition.build] (or [GrammarDefinition.buildFrom] to
/// isolate a single production for testing) runs [resolve] to dereference all
/// symbolic links, deduplicate parameterized invocations, reject direct
/// reference cycles, and produce a runtime parser graph with no indirection
/// overhead. Large grammars decompose horizontally across Dart mixins rather
/// than untyped inheritance hierarchies.
///
/// @docImport 'src/definition/grammar.dart';
/// @docImport 'src/definition/resolve.dart';
library;

export 'src/definition/grammar.dart';
export 'src/definition/reference.dart';
export 'src/definition/resolve.dart';
