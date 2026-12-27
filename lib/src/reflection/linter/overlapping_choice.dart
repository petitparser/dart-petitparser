import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/utils/sequential.dart';
import '../analyzer.dart';
import '../internal/utilities.dart';
import '../linter.dart';

/// Reports reachable inline [SequentialParser] choice branches that share an
/// identical leading child.
final class OverlappingChoiceLinterRule extends LinterRule {
  /// Constructs an overlapping-choice linter rule.
  const new() : super(LinterType.info, 'Overlapping choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      // Stop at the first always-successful branch (later branches are
      // unreachable). A merely nullable branch can still fail, so branches
      // after it remain reachable.
      var activeLimit = children.length;
      for (var i = 0; i < children.length - 1; i++) {
        if (analyzer.isAlwaysSuccessful(children[i])) {
          activeLimit = i + 1;
          break;
        }
      }
      final reported = <int>{};
      for (var i = 0; i < activeLimit; i++) {
        final branchI = children[i];
        if (branchI is! SequentialParser || branchI.children.isEmpty) {
          continue;
        }
        final headI = branchI.children.first;
        for (var j = i + 1; j < activeLimit; j++) {
          if (reported.contains(j)) continue;
          final branchJ = children[j];
          if (branchJ is! SequentialParser || branchJ.children.isEmpty) {
            continue;
          }
          if (branchI.isEqualTo(branchJ)) continue;
          if (!analyzer.isNullable(branchI) &&
              isShadowedChoice(branchI, branchJ)) {
            continue;
          }
          if (headI.isEqualTo(branchJ.children.first)) {
            reported.add(j);
            callback(
              LinterIssue(
                this,
                parser,
                'The choices at index $i and $j share the same leading '
                'prefix ($headI), which can be an indication of an '
                'inefficient grammar. If possible, try extracting the '
                'common prefix from choices.',
                related: List.unmodifiable([branchI, branchJ]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }
}
