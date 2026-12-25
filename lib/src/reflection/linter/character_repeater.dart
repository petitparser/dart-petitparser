import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/repeater/possessive.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports flattened character repeaters that can use string-collecting
/// repeaters instead.
final class CharacterRepeaterLinterRule extends LinterRule {
  /// Constructs a character repeater linter rule.
  const new() : super(LinterType.warning, 'Character repeater');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(delegate: final repeating)) {
      if (repeating case PossessiveRepeatingParser(delegate: final character)) {
        if (character case SingleCharacterParser()) {
          callback(
            LinterIssue(
              this,
              parser,
              'A flattened repeater ($repeating) that delegates to a character '
              'parser ($character) can be much more efficiently implemented '
              'using `starString`, `plusString`, `timesString`, or '
              '`repeatString` that directly returns the underlying String '
              'instead of an intermediate List.',
              related: List.unmodifiable([repeating, character]),
            ),
          );
        }
      }
    }
  }
}
