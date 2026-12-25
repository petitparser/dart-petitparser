import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/possessive.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Replaces flattened possessive character repeaters with
/// [RepeatingCharacterParser].
final class CharacterRepeaterOptimizerRule extends OptimizerRule {
  /// Constructs a character repeater optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case FlattenParser(
      message: final message,
      delegate: final repeating,
    )) {
      if (repeating case PossessiveRepeatingParser<String>(
        delegate: final character,
      )) {
        if (character case SingleCharacterParser()
            when message == null || repeating.min <= 1) {
          replace(
            parser,
            RepeatingCharacterParser(
              character.predicate,
              message ?? character.message,
              repeating.min,
              repeating.max,
            ) as Parser<R>,
          );
        }
      }
    }
  }
}
