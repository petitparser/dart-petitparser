import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports duplicate branches within a [ChoiceParser].
final class RepeatedChoiceLinterRule extends LinterRule {
  /// Constructs a repeated-choice linter rule.
  const new() : super(LinterType.warning, 'Repeated choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length; i++) {
        for (var j = i + 1; j < children.length; j++) {
          if (children[i].isEqualTo(children[j])) {
            callback(
              LinterIssue(
                this,
                parser,
                'The choices at index $i and $j are identical:\n'
                ' $i: ${children[i]}\n'
                ' $j: ${children[j]}\n'
                'The second choice can never succeed and can therefore be '
                'removed.',
                related: List.unmodifiable([children[i], children[j]]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }
}
