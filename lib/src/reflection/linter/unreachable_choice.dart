import '../../core/parser.dart';
import '../../parser/combinator/choice.dart';
import '../analyzer.dart';
import '../internal/formatting.dart';
import '../linter.dart';

/// Reports [ChoiceParser] branches following an always-successful branch.
final class UnreachableChoiceLinterRule extends LinterRule {
  /// Constructs an unreachable-choice linter rule.
  const new() : super(LinterType.warning, 'Unreachable choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length - 1; i++) {
        if (analyzer.isAlwaysSuccessful(children[i])) {
          callback(
            LinterIssue(
              this,
              parser,
              'The choice at index $i always succeeds:\n'
              ' $i: ${children[i]}\n'
              'thus the choices after that can never be reached and can be '
              'removed:\n'
              '${formatIterable(children.sublist(i + 1), offset: i + 1)}',
              related: List.unmodifiable(children.sublist(i)),
              indexes: List.unmodifiable([
                for (var k = i; k < children.length; k++) k,
              ]),
            ),
          );
        }
      }
    }
  }
}
