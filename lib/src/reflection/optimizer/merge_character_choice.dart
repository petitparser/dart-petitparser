import '../../core/parser.dart';
import '../../parser/character/utils/optimize.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/utils/failure_joiner.dart';
import '../analyzer.dart';
import '../internal/character_predicate.dart';
import '../optimize.dart';

/// Merges adjacent [SingleCharacterParser] branches within a [ChoiceParser]
/// into a single character predicate.
final class MergeCharacterChoiceOptimizerRule extends OptimizerRule {
  /// Constructs a merge-character-choice optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case final ChoiceParser<String> choice
        when choice.failureJoiner == selectFirst ||
            choice.failureJoiner == selectLast ||
            choice.failureJoiner == selectFarthest) {
      final merged = <Parser<String>>[];
      final run = <SingleCharacterParser>[];
      var hasMerged = false;

      void flushRun() {
        if (run.length == 1) {
          merged.add(run.single);
        } else if (run.length >= 2) {
          hasMerged = true;
          final ranges = [
            for (final item in run)
              ...characterPredicateRanges(item.predicate)!,
          ];
          final message = choice.failureJoiner == selectFirst
              ? run.first.message
              : run.last.message;
          merged.add(
            SingleCharacterParser(
              optimizedRanges(ranges, unicode: false),
              message,
            ),
          );
        }
        run.clear();
      }

      for (final child in choice.children) {
        if (child is SingleCharacterParser &&
            characterPredicateRanges(child.predicate) != null) {
          run.add(child);
        } else {
          flushRun();
          merged.add(child);
        }
      }
      flushRun();

      if (hasMerged) {
        replace(
          parser,
          (merged.length == 1
                  ? merged.single
                  : merged.toChoiceParser(failureJoiner: choice.failureJoiner))
              as Parser<R>,
        );
      }
    }
  }
}
