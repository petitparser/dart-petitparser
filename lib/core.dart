/// Core abstractions and execution model of the PetitParser framework.
///
/// This library defines the foundational contract shared by all parsers: a
/// [Parser] inspects an immutable [Context] (an input buffer and cursor
/// position) and returns a sealed [Result]—either a [Success] carrying a typed
/// value or a [Failure] carrying an error offset and message. Accessing a
/// failure's value throws a [ParserException].
///
/// Execution supports two complementary paths:
///
/// - **Structured parsing** ([Parser.parseOn]) builds typed values and
///   diagnostic failures.
/// - **Fast parsing** ([Parser.fastParseOn]) validates or advances positions
///   without allocating intermediate result objects.
///
/// Parsers and callbacks are expected to report syntax errors through
/// [Failure] rather than throwing exceptions. Beyond execution, this library
/// provides source-span tracking with line and column mapping ([Token],
/// [Context.location], and [LocationStringExtension.locationAt]) and the
/// structural graph protocol (`children`, `copy`, `replace`, `isEqualTo`) used
/// by reflection and optimization tools.
///
/// {@canonicalFor parser.Parser}
///
/// @docImport 'src/core/context.dart';
/// @docImport 'src/core/exception.dart';
/// @docImport 'src/core/location.dart';
/// @docImport 'src/core/parser.dart';
/// @docImport 'src/core/result.dart';
/// @docImport 'src/core/token.dart';
library;

export 'src/core/context.dart';
export 'src/core/exception.dart';
export 'src/core/location.dart';
export 'src/core/parser.dart';
export 'src/core/result.dart';
export 'src/core/token.dart';
