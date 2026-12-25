import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/misc/newline.dart';
import '../../parser/predicate/character.dart';
import '../../parser/predicate/predicate.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Removes redundant [FlattenParser] wrappers and collapses nested flattens.
final class RemoveUnnecessaryFlattenOptimizerRule extends OptimizerRule {
  /// Constructs a remove-unnecessary-flatten optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case FlattenParser(message: null, :final delegate)) {
      if (delegate is CharacterParser ||
          delegate is FlattenParser ||
          delegate is NewlineParser ||
          delegate is PredicateParser ||
          delegate is StringParser ||
          delegate is RepeatingCharacterParser) {
        replace(parser, delegate as Parser<R>);
      }
    } else if (parser case FlattenParser(
      message: final message?,
      delegate: FlattenParser(:final delegate),
    )) {
      replace(parser, delegate.flatten(message: message) as Parser<R>);
    }
  }
}
