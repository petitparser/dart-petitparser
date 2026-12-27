import '../../core/parser.dart';
import '../../parser/combinator/optional.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [OptionalParser] wrappers whose delegate always succeeds.
final class UnreachableOptionalLinterRule extends LinterRule {
  /// Constructs an unreachable-optional linter rule.
  const new() : super(LinterType.warning, 'Unreachable optional');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case OptionalParser(:final delegate)
        when analyzer.isAlwaysSuccessful(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'An optional parser delegating to an always-successful parser '
          '($delegate) '
          'never fails, so the optional wrapper is redundant.',
          related: List.unmodifiable([delegate]),
        ),
      );
    }
  }
}
