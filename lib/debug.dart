/// Non-invasive debugging, tracing, profiling, and diagnostic instrumentation
/// for parsers.
///
/// This library wraps existing parser graphs without modifying grammar
/// definitions, providing complementary diagnostic views during development and
/// performance tuning:
///
/// - **Execution tracing** ([trace]): records an indented activation tree of
///   parser entries, successes, and failures to pinpoint unexpected matches or
///   error positions.
/// - **Performance profiling** ([profile]): measures invocation, success, and
///   failure counts alongside elapsed time per parser to expose dead rules and
///   hotspots.
/// - **Backtracking detection** ([backtrack]): flags parsers repeatedly
///   re-invoked at the same input positions, sorted by duplicate activations.
/// - **Progress visualization** ([progress]): plots cursor movement as parsing
///   advances and backtracks across the input buffer.
/// - **Farthest-failure diagnostics** ([diagnose]): reports failures at the
///   furthest reached input position along with active rule call stacks.
///
/// Combine instrumentation with filtering predicates and labeled productions
/// to keep output focused in large grammars.
///
/// @docImport 'src/debug/backtrack.dart';
/// @docImport 'src/debug/diagnose.dart';
/// @docImport 'src/debug/profile.dart';
/// @docImport 'src/debug/progress.dart';
/// @docImport 'src/debug/trace.dart';
library;

export 'src/debug/backtrack.dart';
export 'src/debug/diagnose.dart';
export 'src/debug/profile.dart';
export 'src/debug/progress.dart';
export 'src/debug/trace.dart';
