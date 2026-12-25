import '../../core/parser.dart';
import '../../parser/action/trim.dart';
import '../../parser/repeater/repeating.dart';
import '../../parser/repeater/separated.dart';
import '../analyzer.dart';
import '../linter.dart';

/// Reports repeaters and trimmers that can loop indefinitely on empty input.
final class NullableRepeaterLinterRule extends LinterRule {
  /// Constructs a nullable-repeater linter rule.
  const new() : super(LinterType.error, 'Nullable repeater');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser is RepeatingParser && analyzer.isNullable(parser.delegate)) {
      // Separated repeating parsers are fine, unless separator is nullable.
      if (parser is SeparatedRepeatingParser &&
          !analyzer.isNullable(parser.separator)) {
        return;
      }
      callback(
        LinterIssue(
          this,
          parser,
          'A repeater that delegates to a nullable parser causes an infinite '
          'loop when parsing.',
          related: List.unmodifiable([parser.delegate]),
        ),
      );
    } else if (parser is TrimmingParser) {
      final leftNullable = analyzer.isNullable(parser.left);
      final rightNullable = analyzer.isNullable(parser.right);
      if (leftNullable || rightNullable) {
        callback(
          LinterIssue(
            this,
            parser,
            'A trimming parser with a nullable trimmer causes an infinite '
            'loop when parsing.',
            related: List.unmodifiable([
              if (leftNullable) parser.left,
              if (rightNullable && !identical(parser.left, parser.right))
                parser.right,
            ]),
          ),
        );
      }
    }
  }
}
