import '../../core/parser.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/misc/failure.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports unresolved [SettableParser] placeholders still pointing to a
/// [FailureParser].
final class UnresolvedSettableLinterRule extends LinterRule {
  /// Constructs an unresolved-settable linter rule.
  const new() : super(LinterType.error, 'Unresolved settable');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case SettableParser(delegate: FailureParser())) {
      callback(
        LinterIssue(
          this,
          parser,
          'This error is typically a bug in the code where a recursive '
          'grammar was created with `undefined()` that has not been '
          'resolved.',
        ),
      );
    }
  }
}
