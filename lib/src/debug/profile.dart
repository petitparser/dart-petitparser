import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../core/result.dart';
import '../parser/action/continuation.dart';
import '../reflection/transform.dart';

/// Returns a transformed [Parser] that, when used, measures the activation
/// count, success/failure counts, and total time of each parser.
///
/// For example, the snippet
///
/// ```dart
/// final parser = seq2(letter(), word().star());
/// profile(parser).parse('f1234567890');
/// ```
///
/// prints the following output:
///
/// ```text
/// 1	1	0	59	SequenceParser2<String, List<String>>
/// 1	1	0	34	SingleCharacterParser[letter expected]
/// 1	1	0	6	PossessiveRepeatingParser<String>[0..*]
/// 11	10	1	3	SingleCharacterParser[letter or digit expected]
/// ```
///
/// The columns report total activations, successful activations, failed
/// activations, and microseconds spent in each parser and all its children.
///
/// The optional [output] callback can be used to receive [ProfileFrame]
/// objects with the full profiling information at the end of the parse.
@useResult
Parser<R> profile<R>(
  Parser<R> root, {
  void Function(ProfileFrame frame) output = print,
  bool Function(Parser parser)? predicate,
}) {
  final frames = <ProfileFrame>[];
  return transformParser(root, <P>(parser) {
    if (predicate == null || predicate(parser)) {
      final frame = _ProfileFrame(parser);
      frames.add(frame);
      return parser.callCC((continuation, context) {
        frame.count++;
        if (frame.nesting++ == 0) {
          frame.stopwatch.start();
        }
        // Parsers and user callbacks are assumed not to throw during parsing.
        final result = continuation(context);
        if (result is Success) {
          frame.successCount++;
        }
        if (--frame.nesting == 0) {
          frame.stopwatch.stop();
        }
        return result;
      });
    } else {
      return parser;
    }
  }).callCC((continuation, context) {
    final result = continuation(context);
    frames.forEach(output);
    return result;
  });
}

/// Encapsulates the data around a parser profile.
abstract final class ProfileFrame {
  const new _();

  /// The parser of this frame.
  Parser get parser;

  /// The number of times this parser was activated.
  int get count;

  /// The number of times this parser succeeded.
  int get successCount;

  /// The number of times this parser failed.
  int get failureCount => count - successCount;

  /// The total elapsed time in this parser and its children.
  Duration get elapsed;
}

final class _ProfileFrame extends ProfileFrame {
  new(this.parser) : super._();

  int nesting = 0;
  final stopwatch = Stopwatch();

  @override
  final Parser parser;

  @override
  int count = 0;

  @override
  int successCount = 0;

  @override
  Duration get elapsed => stopwatch.elapsed;

  @override
  String toString() =>
      '$count\t$successCount\t$failureCount\t${elapsed.inMicroseconds}\t$parser';
}
