import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/misc/newline.dart';
import '../../parser/predicate/character.dart';
import '../../parser/predicate/predicate.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../../parser/utils/labeled.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports [FlattenParser] wrappers around parsers that already return the
/// accepted input string.
final class UnnecessaryFlattenLinterRule extends LinterRule {
  /// Constructs an unnecessary-flatten linter rule.
  const new() : super(LinterType.warning, 'Unnecessary flatten');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(message: null, delegate: final delegate)) {
      if (delegate is! LabeledParser &&
          (delegate is CharacterParser ||
              delegate is FlattenParser ||
              delegate is NewlineParser ||
              delegate is PredicateParser ||
              delegate is StringParser ||
              delegate is RepeatingCharacterParser)) {
        callback(
          LinterIssue(
            this,
            parser,
            'A flatten parser delegating to a parser ($delegate) that is '
            'returning the accepted input string adds unnecessary overhead and '
            'can be removed.',
            related: List.unmodifiable([delegate]),
          ),
        );
      }
    }
  }
}
