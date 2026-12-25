import 'dart:collection';

import '../../core/parser.dart';
import '../../parser/action/cast.dart';
import '../../parser/action/cast_list.dart';
import '../../parser/action/constant.dart';
import '../../parser/action/continuation.dart';
import '../../parser/action/flatten.dart';
import '../../parser/action/map.dart';
import '../../parser/action/permute.dart';
import '../../parser/action/pick.dart';
import '../../parser/action/token.dart';
import '../../parser/action/trim.dart';
import '../../parser/action/where.dart';
import '../../parser/combinator/not.dart';
import '../../parser/combinator/skip.dart';
import '../../parser/utils/labeled.dart';
import '../analyzer.dart';
import '../internal/formatting.dart';
import '../linter.dart';

/// Reports result-discarding parsers that wrap sub-parsers computing results.
final class UnusedResultLinterRule extends LinterRule {
  /// Constructs an unused-result linter rule.
  const new() : super(LinterType.info, 'Unused result');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final roots = switch (parser) {
      FlattenParser(:final delegate) => [delegate],
      TrimmingParser(:final left, :final right) => [left, right],
      SkipParser(:final before, :final after) => [before, after],
      NotParser(:final delegate) => [delegate],
      ConstantParser(:final delegate) => [delegate],
      _ => null,
    };
    if (roots == null) return;

    final discarded = <Parser>[];
    final visited = Set<Parser>.identity()..add(parser);
    final parents = Map<Parser, Parser?>.identity();
    final queue = Queue<Parser>();
    for (final root in roots) {
      if (visited.add(root)) {
        parents[root] = null;
        queue.add(root);
      }
    }

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (_isBoundary(current)) continue;
      if (_isResultProducing(current)) {
        discarded.add(current);
        continue;
      }
      for (final child in current.children) {
        if (visited.add(child)) {
          parents[child] = current;
          queue.add(child);
        }
      }
    }

    if (discarded.isNotEmpty) {
      final path = <Parser>[];
      Parser? node = discarded.first;
      while (node != null) {
        path.add(node);
        node = parents[node];
      }
      path.add(parser);
      callback(
        LinterIssue(
          this,
          parser,
          'This parser discards the result of its discarded sub-parsers, yet '
          'indirectly refers to one or more parsers that explicitly produce '
          'a result which is then ignored:\n'
          '${formatIterable(path.reversed, offset: 1)}\n'
          'This might point to an inefficient grammar or a possible bug.',
          related: List.unmodifiable(discarded),
        ),
      );
    }
  }

  bool _isBoundary(Parser parser) =>
      parser is LabeledParser ||
      parser is WhereParser ||
      (parser is MapParser && parser.hasSideEffects) ||
      parser is ContinuationParser;

  bool _isResultProducing(Parser parser) =>
      parser is CastParser ||
      parser is CastListParser ||
      parser is ConstantParser ||
      parser is FlattenParser ||
      (parser is MapParser && !parser.hasSideEffects) ||
      parser is PermuteParser ||
      parser is PickParser ||
      parser is TokenParser;
}
