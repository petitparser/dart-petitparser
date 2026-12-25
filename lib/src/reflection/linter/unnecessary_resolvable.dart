import '../../core/parser.dart';
import '../../parser/utils/resolvable.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [ResolvableParser] instances left in a parser graph.
final class UnnecessaryResolvableLinterRule extends LinterRule {
  /// Constructs an unnecessary-resolvable linter rule.
  const new() : super(LinterType.warning, 'Unnecessary resolvable');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ResolvableParser()) {
      callback(
        LinterIssue(
          this,
          parser,
          'Resolvable parsers are used during construction of recursive '
          'grammars. While they typically dispatch to their delegate, '
          'they add unnecessary overhead and can be avoided by removing '
          'them before parsing using `resolve(parser)`.',
        ),
      );
    }
  }
}
