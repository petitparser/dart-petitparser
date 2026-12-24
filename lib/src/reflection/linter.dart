import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'analyzer.dart';
import 'linter_rules.dart';

/// The type of a linter issue.
enum LinterType { info, warning, error }

/// Encapsulates a single linter rule.
@immutable
abstract class LinterRule {
  /// Constructs a new linter rule.
  const new(this.type, this.title);

  /// Severity of issues detected by this rule.
  final LinterType type;

  /// Human readable title of this rule.
  final String title;

  /// Executes this rule using the provided [analyzer] on a [parser].
  ///
  /// Expected to call [callback] zero or more times as issues are detected.
  void run(Analyzer analyzer, Parser parser, LinterCallback callback);

  @override
  String toString() => '$runtimeType(type: $type, title: $title)';
}

/// Encapsulates a single linter issue.
@immutable
final class LinterIssue {
  /// Constructs a new linter issue.
  const new(
    this.rule,
    this.parser,
    this.description, {
    this.related = const [],
    this.indexes = const [],
  });

  /// Rule that identified the issue.
  final LinterRule rule;

  /// Severity of the issue.
  LinterType get type => rule.type;

  /// Title of the issue.
  String get title => rule.title;

  /// Parser object with the issue.
  final Parser parser;

  /// Detailed explanation of the issue.
  final String description;

  /// Secondary parser nodes directly involved in this issue.
  ///
  /// For example: cycle members for `LeftRecursion`, other structurally equal
  /// instances for `DuplicateParser`, conflicting branches for choice rules,
  /// or discarded inner action parsers for `UnusedResult`.
  final List<Parser> related;

  /// Zero-based child indexes within [parser] involved in this issue.
  ///
  /// When non-empty on a multi-child parser diagnostic, entries correspond
  /// positionally to [related] such that
  /// `identical(parser.children[indexes[k]], related[k])`.
  final List<int> indexes;

  @override
  String toString() =>
      '$runtimeType(type: $type, title: $title, '
      'parser: $parser, description: $description)';
}

/// Function signature of a linter callback that is called whenever a linter
/// rule identifies an issue.
typedef LinterCallback = void Function(LinterIssue issue);

/// All default linter rules to be run.
const allLinterRules = [
  CharacterRepeater(),
  DuplicateParser(),
  LeftRecursion(),
  NestedChoice(),
  NullableLimit(),
  NullableLookahead(),
  NullableRepeater(),
  OverlappingChoice(),
  RepeatedChoice(),
  ShadowedChoice(),
  UnmergedCharacterChoice(),
  UnnecessaryFlatten(),
  UnnecessaryResolvable(),
  UnoptimizedFlatten(),
  UnreachableChoice(),
  UnreachableOptional(),
  UnresolvedSettable(),
  UnusedResult(),
];

/// Returns a list of linter issues found when analyzing the parser graph
/// reachable from [parser].
///
/// An existing [analyzer] rooted at [parser] can be passed to reuse cached
/// static analysis across multiple calls.
///
/// The optional [callback] is triggered during the search for each issue
/// discovered.
///
/// A custom list of [rules] can be provided, otherwise [allLinterRules] are
/// used and filtered by the set of [excludedRules] and [excludedTypes] (rules
/// of `LinterType.info` are ignored by default).
List<LinterIssue> linter(
  Parser parser, {
  Analyzer? analyzer,
  LinterCallback? callback,
  List<LinterRule>? rules,
  Set<String> excludedRules = const {},
  Set<LinterType> excludedTypes = const {LinterType.info},
}) {
  assert(
    analyzer == null || analyzer.root == parser,
    'analyzer.root must match parser',
  );
  final issues = <LinterIssue>[];
  final effectiveAnalyzer = analyzer ?? Analyzer(parser);
  final selectedRules =
      rules ??
      allLinterRules
          .where(
            (rule) =>
                !excludedRules.contains(rule.title) &&
                !excludedTypes.contains(rule.type),
          )
          .toList(growable: false);
  for (final parser in effectiveAnalyzer.parsers) {
    for (final rule in selectedRules) {
      rule.run(effectiveAnalyzer, parser, (issue) {
        if (callback != null) {
          callback(issue);
        }
        issues.add(issue);
      });
    }
  }
  return issues;
}
