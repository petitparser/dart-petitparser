import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../core/result.dart';
import '../parser/action/continuation.dart';
import '../reflection/transform.dart';

/// Returns a transformed [root] parser that records the farthest parse
/// failures and their active parser call stacks.
///
/// Whenever the instrumented parse fails, each [DiagnosticFrame] at the
/// furthest reached input position is passed to [output]. This avoids masked
/// shallow error messages produced when outer choice combinators backtrack.
///
/// If [predicate] is provided, only parsers matching the predicate are included
/// in the recorded diagnostics and active call stacks.
///
/// For example, calling:
///
/// ```dart
/// final parser = [
///   seq3(char('('), digit().plusString(), char(')')).flatten(),
///   char('a'),
/// ].toChoiceParser();
/// diagnose(parser).parse('(12x)');
/// ```
///
/// outputs a diagnostic at `1:4: ")" expected` showing the sequence branch
/// where parsing progressed furthest before failing.
@useResult
Parser<R> diagnose<R>(
  Parser<R> root, {
  void Function(DiagnosticFrame frame) output = print,
  bool Function(Parser parser)? predicate,
}) {
  final active = <Parser>[];
  var maxPosition = -1;
  var failures = <DiagnosticFrame>[];
  var sequence = 0;
  return transformParser(root, <P>(parser) {
    if (predicate == null || predicate(parser)) {
      return parser.callCC((continuation, context) {
        active.add(parser);
        final entrySequence = sequence;
        // Parsers and user callbacks are assumed not to throw during parsing.
        final result = continuation(context);
        if (result is Failure) {
          if (result.position > maxPosition) {
            maxPosition = result.position;
            failures = [_DiagnosticFrame(parser, result, List.of(active))];
            sequence++;
          } else if (result.position == maxPosition &&
              sequence == entrySequence) {
            failures.add(_DiagnosticFrame(parser, result, List.of(active)));
            sequence++;
          }
        }
        active.removeLast();
        return result;
      });
    } else {
      return parser;
    }
  }).callCC((continuation, context) {
    active.clear();
    maxPosition = -1;
    failures = [];
    sequence = 0;
    final result = continuation(context);
    if (result is Failure) {
      failures.forEach(output);
    }
    return result;
  });
}

/// Encapsulates a farthest failure recorded by [diagnose].
abstract final class DiagnosticFrame {
  const new _();

  /// The innermost instrumented parser that failed at [position].
  Parser get parser;

  /// The failure result at [position].
  Failure get failure;

  /// The active instrumented parser call stack when [failure] occurred,
  /// ordered from the outermost parser down to [parser].
  List<Parser> get stack;

  /// The zero-based offset in the input buffer where [failure] occurred.
  int get position => failure.position;

  /// The 1-based `(line, column)` location where [failure] occurred.
  ({int line, int column}) get location => failure.location;
}

final class _DiagnosticFrame extends DiagnosticFrame {
  new(this.parser, this.failure, List<Parser> stack)
    : stack = List.unmodifiable(stack),
      super._();

  @override
  final Parser parser;

  @override
  final Failure failure;

  @override
  final List<Parser> stack;

  @override
  String toString() =>
      '${failure.toPositionString()}: ${failure.message} (${stack.join(' > ')})';
}
