import '../../core/parser.dart';
import '../analyzer.dart';
import '../internal/formatting.dart';
import '../linter.dart';

/// Reports parsers that directly or indirectly invoke themselves without
/// consuming input.
final class LeftRecursionLinterRule extends LinterRule {
  /// Constructs a left-recursion linter rule.
  const new() : super(LinterType.error, 'Left recursion');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final cycle = analyzer.cycleSet(parser);
    if (cycle.isNotEmpty) {
      callback(
        LinterIssue(
          this,
          parser,
          'The parsers directly or indirectly refers to itself without '
          'consuming input:\n'
          '${formatIterable(cycle, offset: 1)}\n'
          'This causes an infinite loop when parsing.',
          related: List.unmodifiable(cycle),
        ),
      );
    }
  }
}
