import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/utils/failure_joiner.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Removes duplicate and unreachable branches from a [ChoiceParser].
final class PruneChoiceOptimizerRule extends OptimizerRule {
  /// Constructs a prune-choice optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is ChoiceParser<R>) {
      final pruned = <Parser<R>>[];
      for (final child in parser.children) {
        if (parser.failureJoiner != selectFarthestJoined &&
            pruned.any(child.isEqualTo)) {
          continue;
        }
        pruned.add(child);
        if (analyzer.isAlwaysSuccessful(child)) {
          break;
        }
      }
      if (pruned.length == 1) {
        replace(parser, pruned.single);
      } else if (pruned.length < parser.children.length) {
        replace(
          parser,
          pruned.toChoiceParser(failureJoiner: parser.failureJoiner),
        );
      }
    }
  }
}
