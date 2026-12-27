import '../../core/parser.dart';
import '../../parser/action/trim.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/combinator/skip.dart';
import '../../parser/misc/epsilon.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Simplifies always-successful optionals, empty skips, and nested matching
/// trimmers.
final class SimplifyCombinatorsOptimizerRule extends OptimizerRule {
  /// Constructs a simplify-combinators optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case OptionalParser(:final Parser<R> delegate)
        when analyzer.isAlwaysSuccessful(delegate)) {
      replace(parser, delegate);
    } else if (parser case SkipParser<R>(
      before: EpsilonParser(),
      :final delegate,
      after: EpsilonParser(),
    )) {
      replace(parser, delegate);
    } else if (parser
        case TrimmingParser<R>(
          left: final l1,
          right: final r1,
          delegate: TrimmingParser<R>(
            left: final l2,
            right: final r2,
            delegate: final inner,
          ),
        )
        when l1.isEqualTo(l2) && r1.isEqualTo(r2)) {
      replace(parser, TrimmingParser<R>(inner, l1, r1));
    }
  }
}
