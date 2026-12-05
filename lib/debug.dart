/// Non-invasive debugging, tracing, and profiling instrumentation for parsers.
///
/// This library wraps existing parser graphs without modifying grammar
/// definitions, providing three complementary diagnostic views during
/// development and performance tuning:
///
/// - **Execution tracing** ([trace]): records an indented activation tree of
///   parser entries, successes, and failures to pinpoint unexpected matches or
///   error positions.
/// - **Performance profiling** ([profile]): measures invocation counts and
///   elapsed time per parser to expose backtracking hotspots.
/// - **Progress visualization** ([progress]): plots cursor movement as parsing
///   advances and backtracks across the input buffer.
///
/// Combine instrumentation with filtering predicates and labeled productions
/// to keep output focused in large grammars.
///
/// @docImport 'src/debug/profile.dart';
/// @docImport 'src/debug/progress.dart';
/// @docImport 'src/debug/trace.dart';
library;

export 'src/debug/backtrack.dart';
export 'src/debug/diagnose.dart';
export 'src/debug/profile.dart';
export 'src/debug/progress.dart';
export 'src/debug/trace.dart';
