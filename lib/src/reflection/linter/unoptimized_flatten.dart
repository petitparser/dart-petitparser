import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [FlattenParser] instances without a failure message, which cannot
/// use fast parsing mode.
final class UnoptimizedFlattenLinterRule extends LinterRule {
  /// Constructs an unoptimized-flatten linter rule.
  const new() : super(LinterType.info, 'Unoptimized flatten');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(message: null)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A flatten parser without an error message is unable to switch '
          'to the fast parsing mode. This can lead to inefficient parsers '
          'and can usually easily fixed by providing an error message '
          'that should be used in case the delegate fails to parse.',
        ),
      );
    }
  }
}
