import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/utils/labeled.dart';
import 'analyzer.dart';
import 'optimizer/character_repeater.dart';
import 'optimizer/flatten_choice.dart';
import 'optimizer/merge_character_choice.dart';
import 'optimizer/merge_string_sequence.dart';
import 'optimizer/prune_choice.dart';
import 'optimizer/remove_delegate.dart';
import 'optimizer/remove_duplicate.dart';
import 'optimizer/remove_unnecessary_flatten.dart';
import 'optimizer/simplify_combinators.dart';

/// Callback invoked to replace [source] with [target] during optimization.
typedef ReplaceParser<R> = void Function(Parser<R> source, Parser<R> target);

/// Encapsulates a single optimization rule.
@immutable
abstract class OptimizerRule {
  /// Constructs a new optimization rule.
  const new();

  /// Executes this rule using the provided [analyzer] on a [parser].
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace);
}

/// Deprecated alias for [OptimizerRule].
@Deprecated('Use OptimizerRule instead.')
typedef OptimizeRule = OptimizerRule;

/// All default optimizer rules to be run.
const allOptimizerRules = [
  CharacterRepeaterOptimizerRule(),
  FlattenChoiceOptimizerRule(),
  MergeCharacterChoiceOptimizerRule(),
  MergeStringSequenceOptimizerRule(),
  PruneChoiceOptimizerRule(),
  RemoveDelegateOptimizerRule(),
  RemoveDuplicateOptimizerRule(),
  RemoveUnnecessaryFlattenOptimizerRule(),
  SimplifyCombinatorsOptimizerRule(),
];

const _allOptimizerRulesPreservingLabels = [
  CharacterRepeaterOptimizerRule(),
  FlattenChoiceOptimizerRule(),
  MergeCharacterChoiceOptimizerRule(),
  MergeStringSequenceOptimizerRule(),
  PruneChoiceOptimizerRule(),
  RemoveDelegateOptimizerRule(preserveLabels: true),
  RemoveDuplicateOptimizerRule(),
  RemoveUnnecessaryFlattenOptimizerRule(),
  SimplifyCombinatorsOptimizerRule(),
];

/// Returns an in-place optimized version of the parser.
///
/// When [preserveLabels] is `true`, labeled parser boundaries are kept intact
/// during optimization.
@useResult
Parser<R> optimize<R>(
  Parser<R> parser, {
  ReplaceParser<dynamic>? callback,
  List<OptimizerRule>? rules,
  bool preserveLabels = false,
}) {
  const maxIterations = 100;
  final selectedRules = rules == null
      ? (preserveLabels
            ? _allOptimizerRulesPreservingLabels
            : allOptimizerRules)
      : preserveLabels
      ? [
          for (final rule in rules)
            if (rule is RemoveDelegateOptimizerRule)
              const RemoveDelegateOptimizerRule(preserveLabels: true)
            else
              rule,
        ]
      : rules;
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
