import '../../core/parser.dart';
import '../../parser/repeater/limited.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [LimitedRepeatingParser] instances whose limit can match empty
/// input.
final class NullableLimitLinterRule extends LinterRule {
  /// Constructs a nullable-limit linter rule.
  const new() : super(LinterType.warning, 'Nullable limit');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case LimitedRepeatingParser(:final limit)
        when analyzer.isNullable(limit)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A limited repeating parser with a nullable limit ($limit) matches '
          'the limit immediately without consuming elements.',
          related: List.unmodifiable([limit]),
        ),
      );
    }
  }
}
