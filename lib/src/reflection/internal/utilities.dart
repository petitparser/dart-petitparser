import '../../core/parser.dart';
import '../../parser/action/trim.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/misc/epsilon.dart';
import '../../parser/misc/position.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/limited.dart';
import '../../parser/repeater/repeating.dart';
import '../../parser/repeater/separated.dart';
import '../../parser/utils/sequential.dart';

/// Returns `true`, if [parser] is directly nullable.
///
/// This means that the parser can succeed without involving any other parsers.
bool isNullable(Parser parser) =>
    parser is OptionalParser ||
    parser is EpsilonParser ||
    parser is PositionParser ||
    (parser is StringParser && parser.literal.isEmpty) ||
    (parser is RepeatingParser && parser.min == 0) ||
    (parser is RepeatingCharacterParser && parser.min == 0);

/// Returns `true`, if [parser] is a terminal or leaf parser.
///
/// This means it does not delegate to any other parser.
bool isTerminal(Parser parser) => parser.children.isEmpty;

/// Returns `true`, if [parser] consumes its children in the declared
/// sequence.
bool isSequence(Parser parser) =>
    parser is SequentialParser && parser.children.length > 1;

/// A step in a sequential execution, where `optional` indicates the step may
/// match zero times regardless of `parser`'s own nullability.
typedef SequenceStep = ({Parser parser, bool optional});

/// Returns the sequential execution steps of [parser] for first-set and
/// cycle-set analysis, or `null` if [parser] is not sequential.
List<SequenceStep>? sequenceSteps(Parser parser) => switch (parser) {
  TrimmingParser(:final left, :final delegate, :final right) => [
    (parser: left, optional: true),
    (parser: delegate, optional: false),
    (parser: right, optional: true),
  ],
  SeparatedRepeatingParser(:final delegate, :final separator) => [
    (parser: delegate, optional: false),
    (parser: separator, optional: true),
  ],
  LimitedRepeatingParser(:final delegate, :final limit, :final min) => [
    (parser: delegate, optional: min == 0),
    (parser: limit, optional: true),
  ],
  _ when isSequence(parser) => [
    for (final child in parser.children) (parser: child, optional: false),
  ],
  _ => null,
};

/// Returns the unrolled sequential steps of [parser] for follow-set analysis,
/// or `null` if [parser]'s children inherit its follow-set directly.
List<SequenceStep>? followSteps(Parser parser) => switch (parser) {
  TrimmingParser(:final left, :final delegate, :final right) => [
    (parser: left, optional: true),
    (parser: left, optional: true),
    (parser: delegate, optional: false),
    (parser: right, optional: true),
    (parser: right, optional: true),
  ],
  SeparatedRepeatingParser(:final delegate, :final separator) => [
    (parser: delegate, optional: false),
    (parser: separator, optional: false),
    (parser: delegate, optional: false),
    (parser: separator, optional: false),
    (parser: delegate, optional: false),
  ],
  _ when isSequence(parser) => [
    for (final child in parser.children) (parser: child, optional: false),
  ],
  RepeatingParser(:final children) => [
    (parser: children[0], optional: false),
    for (final child in children) (parser: child, optional: false),
  ],
  _ => null,
};

/// Adds all [elements] to [result].
///
/// Returns `true` if [result] was changed.
bool addAll<T>(Set<T> result, Iterable<T> elements) {
  var changed = false;
  for (final element in elements) {
    changed |= result.add(element);
  }
  return changed;
}

/// Adds all non-nullable [elements] to [result].
///
/// Returns `true` if [result] was changed.
bool addAllNonNullable(Set<Parser> result, Iterable<Parser> elements) {
  var changed = false;
  for (final element in elements) {
    if (!isNullable(element)) {
      changed |= result.add(element);
    }
  }
  return changed;
}

/// Tests if two sets of parsers are equal.
bool isParserIterableEqual(Iterable<Parser> first, Iterable<Parser> second) {
  for (final one in first) {
    if (!second.any(one.isEqualTo)) {
      return false;
    }
  }
  for (final two in second) {
    if (!first.any(two.isEqualTo)) {
      return false;
    }
  }
  return true;
}
