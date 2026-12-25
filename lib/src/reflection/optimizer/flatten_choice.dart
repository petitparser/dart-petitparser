import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/utils/failure_joiner.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Flattens nested [ChoiceParser] branches with matching failure joiners.
final class FlattenChoiceOptimizerRule extends OptimizerRule {
  /// Constructs a flatten-choice optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is ChoiceParser<R>) {
      final visited = <Parser>{parser};
      final children = <Parser<R>>[];
      if (_flatten(parser, parser.failureJoiner, visited, children)) {
        replace(
          parser,
          children.toChoiceParser(failureJoiner: parser.failureJoiner),
        );
      }
    }
  }

  bool _flatten<R>(
    ChoiceParser<R> choice,
    FailureJoiner failureJoiner,
    Set<Parser> visited,
    List<Parser<R>> output,
  ) {
    var flattened = false;
    for (final child in choice.children) {
      if (child is ChoiceParser<R> &&
          child.failureJoiner == failureJoiner &&
          visited.add(child)) {
        flattened = true;
        _flatten(child, failureJoiner, visited, output);
      } else {
        output.add(child);
      }
    }
    return flattened;
  }
}
