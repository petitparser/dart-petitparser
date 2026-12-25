import '../../core/parser.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Deduplicates structurally equal parser instances across the graph.
final class RemoveDuplicateOptimizerRule extends OptimizerRule {
  /// Constructs a remove-duplicate optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    final other = analyzer.equalParsers(parser).first;
    if (parser != other) {
      replace(parser, other as Parser<R>);
    }
  }
}
