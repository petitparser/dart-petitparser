import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [ChoiceParser] branches that are themselves nested choices.
final class NestedChoiceLinterRule extends LinterRule {
  /// Constructs a nested-choice linter rule.
  const new() : super(LinterType.info, 'Nested choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(
      children: final children,
      failureJoiner: final failureJoiner,
    )) {
      for (var i = 0; i < children.length; i++) {
        final child = children[i];
        if (child case ChoiceParser(failureJoiner: final childJoiner)
            when childJoiner == failureJoiner) {
          callback(
            LinterIssue(
              this,
              parser,
              'The choice at index $i is another choice ($child) that adds '
              'unnecessary overhead that can be avoided by flattening it into '
              'the parent.',
              related: List.unmodifiable([child]),
              indexes: List.unmodifiable([i]),
            ),
          );
        }
      }
    }
  }
}
