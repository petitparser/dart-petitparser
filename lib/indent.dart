/// Indentation-sensitive parsing support for off-side rule languages.
///
/// Languages such as Python and YAML convey block structure through leading
/// whitespace rather than explicit delimiters. [Indent] coordinates a stack of
/// active indentation prefixes so grammars can match the current level and
/// scope nested blocks with automatic state rollback on both normal exit and
/// backtracking failures.
///
/// Indentation matching is customizable to spaces, tabs, or arbitrary prefix
/// parsers. Because an [Indent] instance maintains mutable per-parse state,
/// create separate instances rather than sharing one across concurrent parses.
///
/// @docImport 'src/indent/indent.dart';
library;

export 'src/indent/indent.dart';
