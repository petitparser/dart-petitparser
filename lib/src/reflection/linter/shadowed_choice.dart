import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../analyzer.dart';
import '../internal/utilities.dart';
import '../linter.dart';

/// Reports [ChoiceParser] branches that are shadowed by an earlier more
/// general branch.
final class ShadowedChoiceLinterRule extends LinterRule {
  /// Constructs a shadowed-choice linter rule.
  const new() : super(LinterType.warning, 'Shadowed choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length; i++) {
        final first = children[i];
        if (analyzer.isNullable(first)) continue;
        for (var j = i + 1; j < children.length; j++) {
          final second = children[j];
          if (first.isEqualTo(second)) continue;
          if (isShadowedChoice(first, second)) {
            callback(
              LinterIssue(
                this,
                parser,
                'The choice at index $i ($first) shadows index $j ($second), '
                'so the later choice can never match. Reorder the more '
                'specific choice first.',
                related: List.unmodifiable([first, second]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }
}
