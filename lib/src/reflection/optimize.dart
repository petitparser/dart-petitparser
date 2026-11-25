import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'analyzer.dart';
import 'internal/optimize_rules.dart';

/// Callback invoked to replace [source] with [target] during optimization.
typedef ReplaceParser<R> = void Function(Parser<R> source, Parser<R> target);

/// Encapsulates a single optimization rule.
@immutable
abstract class OptimizeRule {
  /// Constructs a new optimization rule.
  const new();

  /// Executes this rule using the provided [analyzer] on a [parser].
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace);
}

/// All default optimizer rules to be run.
const allOptimizerRules = [
  CharacterRepeater(),
  FlattenChoice(),
  RemoveDelegate(),
  RemoveDuplicate(),
];

/// Returns an in-place optimized version of the parser.
@useResult
Parser<R> optimize<R>(
  Parser<R> parser, {
  ReplaceParser<dynamic>? callback,
  List<OptimizeRule>? rules,
}) {
  final analyzer = Analyzer(parser);
  final selectedRules = rules ?? allOptimizerRules;
  final replacements = <Parser, Parser>{};
  for (final parser in analyzer.parsers) {
    parser.captureResultGeneric(<P>(parser) {
      for (final rule in selectedRules) {
        rule.run<P>(analyzer, parser, (a, b) {
          if (callback != null) callback(a, b);
          replacements[a] = b;
        });
      }
    });
  }
  if (replacements.isNotEmpty) {
    final resolvedReplacements = <Parser, Parser>{};
    for (final key in replacements.keys) {
      var target = replacements[key]!;
      final visited = <Parser>{key};
      while (replacements.containsKey(target) && visited.add(target)) {
        target = replacements[target]!;
      }
      if (key != target) {
        resolvedReplacements[key] = target;
      }
    }
    if (resolvedReplacements.isNotEmpty) {
      final targets = {...analyzer.parsers, ...resolvedReplacements.values};
      for (final target in targets) {
        for (final replacement in resolvedReplacements.entries) {
          target.replace(replacement.key, replacement.value);
        }
      }
      return resolvedReplacements[parser] as Parser<R>? ?? parser;
    }
  }
  return parser;
}
