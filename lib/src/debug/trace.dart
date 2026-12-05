import 'package:meta/meta.dart';

import '../core/context.dart';
import '../core/parser.dart';
import '../core/result.dart';
import '../parser/action/continuation.dart';
import '../reflection/transform.dart';

/// Returns a transformed [Parser] that, when used to read input, prints a trace
/// of all activated parsers and their respective parse results.
///
/// For example, the snippet
///
/// ```dart
/// final parser = seq2(letter(), word().star());
/// trace(parser).parse('f1');
/// ```
///
/// produces the following output:
///
/// ```text
/// SequenceParser2<String, List<String>>
///   SingleCharacterParser[letter expected]
///   Success<String>[1:2]: f
///   PossessiveRepeatingParser<String>[0..*]
///     SingleCharacterParser[letter or digit expected]
///     Success<String>[1:3]: 1
///     SingleCharacterParser[letter or digit expected]
///     Failure[1:3]: letter or digit expected
///   Success<List<String>>[1:3]: [1]
/// Success<(String, List<String>)>[1:3]: (f, [1])
/// ```
///
/// Indentation signifies the activation of a parser object. Reverse indentation
/// signifies the returning of a parse result either with a success or failure
/// context.
///
/// The optional [output] callback can be used to continuously receive
/// [TraceEvent] objects with current enter and exit data.
@useResult
Parser<R> trace<R>(
  Parser<R> root, {
  void Function(TraceEvent event) output = print,
  bool Function(Parser parser)? predicate,
}) {
  TraceEvent? parent;
  return transformParser(root, <P>(parser) {
    if (predicate == null || predicate(parser)) {
      return parser.callCC((continuation, context) {
        final currentParent = parent;
        output(parent = _TraceEvent(currentParent, parser, context));
        // Parsers and user callbacks are assumed not to throw during parsing.
        final result = continuation(context);
        output(_TraceEvent(currentParent, parser, context, result));
        parent = currentParent;
        return result;
      });
    } else {
      return parser;
    }
  });
}

/// Encapsulates the entry and exit data around a parser trace.
abstract final class TraceEvent {
  const new _();

  /// The parent trace event.
  TraceEvent? get parent;

  /// The parser of this event.
  Parser get parser;

  /// The activation context of this event.
  Context get context;

  /// The result if this is an exit event, otherwise `null`.
  Result<dynamic>? get result;

  /// The nesting level of this event.
  int get level;
}

final class _TraceEvent extends TraceEvent {
  new(this.parent, this.parser, this.context, [this.result])
    : level = parent == null ? 0 : parent.level + 1,
      super._();

  @override
  final TraceEvent? parent;

  @override
  final int level;

  @override
  final Parser parser;

  @override
  final Context context;

  @override
  final Result<dynamic>? result;

  @override
  String toString() => '${'  ' * level}${result ?? parser}';
}
