import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/character/predicate/char.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/predicate/string.dart';
import '../../parser/utils/sequential.dart';
import '../analyzer.dart';
import '../optimize.dart';

/// Merges flattened sequences of single-character and string literals into a
/// single [StringParser].
final class MergeStringSequenceOptimizerRule extends OptimizerRule {
  /// Constructs a merge-string-sequence optimizer rule.
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser
        case FlattenParser(message: final message?, delegate: final delegate)
        when delegate is SequentialParser && delegate.children.length >= 2) {
      final buffer = StringBuffer();
      for (final child in delegate.children) {
        if (child case SingleCharacterParser(
          predicate: SingleCharPredicate(:final charCode),
        )) {
          buffer.writeCharCode(charCode);
        } else if (child is StringParser && child is! StringIgnoreCaseParser) {
          buffer.write(child.literal);
        } else {
          return;
        }
      }
      replace(parser, StringParser(buffer.toString(), message) as Parser<R>);
    }
  }
}
