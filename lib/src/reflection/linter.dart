import 'package:meta/meta.dart';

import '../core/parser.dart';
import 'analyzer.dart';
import 'linter/character_repeater.dart';
import 'linter/duplicate_parser.dart';
import 'linter/left_recursion.dart';
import 'linter/nested_choice.dart';
import 'linter/nullable_limit.dart';
import 'linter/nullable_lookahead.dart';
import 'linter/nullable_repeater.dart';
import 'linter/overlapping_choice.dart';
import 'linter/repeated_choice.dart';
import 'linter/shadowed_choice.dart';
import 'linter/unmerged_character_choice.dart';
import 'linter/unnecessary_flatten.dart';
import 'linter/unnecessary_resolvable.dart';
import 'linter/unoptimized_flatten.dart';
import 'linter/unreachable_choice.dart';
import 'linter/unreachable_optional.dart';
import 'linter/unresolved_settable.dart';
import 'linter/unused_result.dart';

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
  /// For example: cycle members for [LeftRecursionLinterRule], other
  /// structurally equal instances for [DuplicateParserLinterRule], conflicting
  /// branches for choice rules, or discarded inner action parsers for
  /// [UnusedResultLinterRule].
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
  CharacterRepeaterLinterRule(),
  DuplicateParserLinterRule(),
  LeftRecursionLinterRule(),
  NestedChoiceLinterRule(),
  NullableLimitLinterRule(),
  NullableLookaheadLinterRule(),
  NullableRepeaterLinterRule(),
  OverlappingChoiceLinterRule(),
  RepeatedChoiceLinterRule(),
  ShadowedChoiceLinterRule(),
  UnmergedCharacterChoiceLinterRule(),
  UnnecessaryFlattenLinterRule(),
  UnnecessaryResolvableLinterRule(),
  UnoptimizedFlattenLinterRule(),
  UnreachableChoiceLinterRule(),
  UnreachableOptionalLinterRule(),
  UnresolvedSettableLinterRule(),
  UnusedResultLinterRule(),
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
