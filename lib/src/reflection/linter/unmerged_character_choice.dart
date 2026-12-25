import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/utils/failure_joiner.dart';
import '../analyzer.dart';
import '../internal/character_predicate.dart';
import '../linter.dart';

/// Reports adjacent single-character [ChoiceParser] branches that can be
/// merged into a single character predicate.
final class UnmergedCharacterChoiceLinterRule extends LinterRule {
  /// Constructs an unmerged-character-choice linter rule.
  const new() : super(LinterType.info, 'Unmerged character choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser
        case ChoiceParser(
          children: final children,
          failureJoiner: final failureJoiner,
        )
        when failureJoiner == selectFirst ||
            failureJoiner == selectLast ||
            failureJoiner == selectFarthest) {
      var start = -1;
      for (var i = 0; i <= children.length; i++) {
        final isMergeable =
            i < children.length &&
            children[i] is SingleCharacterParser &&
            characterPredicateRanges(
                  (children[i] as SingleCharacterParser).predicate,
                ) !=
                null;
        if (isMergeable) {
          if (start < 0) start = i;
        } else if (start >= 0) {
          if (i - start >= 2) {
            callback(
              LinterIssue(
                this,
                parser,
                'The adjacent character choices from index $start to ${i - 1} '
                'can be combined into a single character predicate or merged '
                'with `optimize()`.',
                related: List.unmodifiable(children.sublist(start, i)),
                indexes: List.unmodifiable([for (var k = start; k < i; k++) k]),
              ),
            );
          }
          start = -1;
        }
      }
    }
  }
}
