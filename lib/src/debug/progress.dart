import 'package:meta/meta.dart';

import '../core/context.dart';
import '../core/parser.dart';
import '../parser/action/continuation.dart';
import '../reflection/transform.dart';

/// Returns a transformed [Parser] that, when used to read input, visually
/// prints its progress.
///
/// For example, the snippet
///
/// ```dart
/// final parser = seq2(letter(), word().star());
/// progress(parser).parse('f123');
/// ```
///
/// prints the following output:
///
/// ```text
/// * SequenceParser2<String, List<String>>
/// * SingleCharacterParser[letter expected]
/// ** PossessiveRepeatingParser<String>[0..*]
/// ** SingleCharacterParser[letter or digit expected]
/// *** SingleCharacterParser[letter or digit expected]
/// **** SingleCharacterParser[letter or digit expected]
/// ***** SingleCharacterParser[letter or digit expected]
/// ```
///
/// Jumps backwards mean that the parser is back-tracking. Often choices can
/// be reordered to avoid such expensive parses.
///
/// The optional [output] callback can be used to continuously receive
/// [ProgressFrame] updates with the current progress information.
@useResult
Parser<R> progress<R>(
  Parser<R> root, {
  void Function(ProgressFrame frame) output = print,
  bool Function(Parser parser)? predicate,
}) => transformParser(root, <P>(parser) {
  if (predicate == null || predicate(parser)) {
    return parser.callCC((continuation, context) {
      output(_ProgressFrame(parser, context));
      return continuation(context);
    });
  } else {
    return parser;
  }
});

/// Encapsulates the data around a parser progress.
abstract final class ProgressFrame {
  const new _();

  /// The parser of this frame.
  Parser get parser;

  /// The activation context of this frame.
  Context get context;

  /// The current position in the input.
  int get position => context.position;
}

final class _ProgressFrame extends ProgressFrame {
  new(this.parser, this.context) : super._();

  @override
  final Parser parser;

  @override
  final Context context;

  @override
  String toString() => '${'*' * (1 + position)} $parser';
}
