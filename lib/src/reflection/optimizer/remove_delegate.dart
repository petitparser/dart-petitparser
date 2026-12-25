import '../../core/parser.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/misc/label.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Unwraps redundant [SettableParser] and optionally [LabelParser] delegates.
final class RemoveDelegateOptimizerRule extends OptimizerRule {
  /// Constructs a remove-delegate optimizer rule.
  const new({this.preserveLabels = false});

  /// Whether to keep [LabelParser] wrappers intact.
  final bool preserveLabels;

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    final first = _unwrap<R>(parser);
    if (first == null) return;
    var target = first;
    final seen = <Parser<R>>{parser};
    while (seen.add(target)) {
      final next = _unwrap<R>(target);
      if (next == null) break;
      target = next;
    }
    if (target != parser) {
      replace(parser, target);
    }
  }

  Parser<R>? _unwrap<R>(Parser parser) {
    if (parser is SettableParser<R>) return parser.delegate;
    if (!preserveLabels && parser is LabelParser<R>) return parser.delegate;
    return null;
  }
}
