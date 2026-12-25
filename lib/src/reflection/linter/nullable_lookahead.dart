import '../../core/parser.dart';
import '../../parser/combinator/and.dart';
import '../../parser/combinator/not.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports positive or negative lookahead parsers whose delegate is nullable.
final class NullableLookaheadLinterRule extends LinterRule {
  /// Constructs a nullable-lookahead linter rule.
  const new() : super(LinterType.warning, 'Nullable lookahead');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case AndParser(:final delegate)
        when analyzer.isNullable(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A positive lookahead delegating to a nullable parser ($delegate) '
          'always succeeds.',
          related: List.unmodifiable([delegate]),
        ),
      );
    } else if (parser case NotParser(:final delegate)
        when analyzer.isNullable(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A negative lookahead delegating to a nullable parser ($delegate) '
          'always fails.',
          related: List.unmodifiable([delegate]),
        ),
      );
    }
  }
}
