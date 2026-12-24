import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/utils/labeled.dart';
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
  MergeCharacterChoice(),
  MergeStringSequence(),
  PruneChoice(),
  RemoveDelegate(),
  RemoveDuplicate(),
  RemoveUnnecessaryFlatten(),
  SimplifyCombinators(),
];

const _allOptimizerRulesPreservingLabels = [
  CharacterRepeater(),
  FlattenChoice(),
  MergeCharacterChoice(),
  MergeStringSequence(),
  PruneChoice(),
  RemoveDelegate(preserveLabels: true),
  RemoveDuplicate(),
  RemoveUnnecessaryFlatten(),
  SimplifyCombinators(),
];

/// Returns an in-place optimized version of the parser.
///
/// When [preserveLabels] is `true`, labeled parser boundaries are kept intact
/// during optimization.
@useResult
Parser<R> optimize<R>(
  Parser<R> parser, {
  ReplaceParser<dynamic>? callback,
  List<OptimizeRule>? rules,
  bool preserveLabels = false,
}) {
  const maxIterations = 100;
  final selectedRules =
      rules ??
      (preserveLabels ? _allOptimizerRulesPreservingLabels : allOptimizerRules);
  var current = parser;
  for (var iteration = 0; iteration < maxIterations; iteration++) {
    final analyzer = Analyzer(current);
    final replacements = <Parser, Parser>{};
    for (final node in analyzer.parsers) {
      node.captureResultGeneric(<P>(node) {
        for (final rule in selectedRules) {
          var replaced = false;
          rule.run<P>(analyzer, node, (a, b) {
            if (a != b) {
              if (preserveLabels &&
                  a is LabeledParser<P> &&
                  (b is! LabeledParser<P> || b.label != a.label)) {
                return;
              }
              if (callback != null) callback(a, b);
              replacements[a] = b;
              if (a == node) replaced = true;
            }
          });
          if (replaced) break;
        }
      });
    }
    if (replacements.isEmpty) break;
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
    if (resolvedReplacements.isEmpty) break;
    final targets = {...analyzer.parsers, ...resolvedReplacements.values};
    for (final target in targets) {
      for (final replacement in resolvedReplacements.entries) {
        target.replace(replacement.key, replacement.value);
      }
    }
    current = resolvedReplacements[current] as Parser<R>? ?? current;
  }
  return current;
}
