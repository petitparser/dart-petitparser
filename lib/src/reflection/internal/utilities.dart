import '../../core/parser.dart';
import '../../parser/action/trim.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/misc/epsilon.dart';
import '../../parser/misc/position.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/limited.dart';
import '../../parser/repeater/repeating.dart';
import '../../parser/repeater/separated.dart';
import '../../parser/utils/sequential.dart';
import 'character_predicate.dart';

// Returns `true`, if [parser] is directly nullable.
//
// This means that the parser can succeed without involving any other parsers.
bool isNullable(Parser parser) =>
    parser is OptionalParser ||
    parser is EpsilonParser ||
    parser is PositionParser ||
    (parser is StringParser && parser.literal.isEmpty) ||
    (parser is RepeatingParser && parser.min == 0) ||
    (parser is RepeatingCharacterParser && parser.min == 0);

// Returns `true`, if [parser] is a terminal or leaf parser.
//
// This means it does not delegate to any other parser.
bool isTerminal(Parser parser) => parser.children.isEmpty;

// Returns `true`, if [parser] consumes its children in the declared
// sequence.
bool isSequence(Parser parser) =>
    parser is SequentialParser && parser.children.length > 1;

// A step in a sequential execution, where `optional` indicates the step may
// match zero times regardless of `parser`'s own nullability.
typedef SequenceStep = ({Parser parser, bool optional});

// Returns the sequential execution steps of [parser] for first-set and
// cycle-set analysis, or `null` if [parser] is not sequential.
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

// Returns the unrolled sequential steps of [parser] for follow-set analysis,
// or `null` if [parser]'s children inherit its follow-set directly.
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

// Adds all [elements] to [result].
//
// Returns `true` if [result] was changed.
bool addAll<T>(Set<T> result, Iterable<T> elements) {
  var changed = false;
  for (final element in elements) {
    changed |= result.add(element);
  }
  return changed;
}

// Adds all non-nullable [elements] to [result].
//
// Returns `true` if [result] was changed.
bool addAllNonNullable(Set<Parser> result, Iterable<Parser> elements) {
  var changed = false;
  for (final element in elements) {
    if (!isNullable(element)) {
      changed |= result.add(element);
    }
  }
  return changed;
}

// Returns `true` if a non-nullable [first] choice branch shadows [second].
bool isShadowedChoice(Parser first, Parser second) {
  if (first is StringIgnoreCaseParser && second is StringParser) {
    return _startsWithIgnoreCase(second.literal, first.literal);
  }
  if (first is StringParser && second is StringParser) {
    return second is! StringIgnoreCaseParser &&
        second.literal.startsWith(first.literal);
  }
  if (first is SingleCharacterParser &&
      second is StringParser &&
      second.literal.isNotEmpty) {
    final code = second.literal.codeUnitAt(0);
    if (second is StringIgnoreCaseParser) {
      final lower = code | 0x20;
      if (0x61 <= lower && lower <= 0x7a) {
        return first.predicate.test(lower) &&
            first.predicate.test(lower & ~0x20);
      }
    }
    return first.predicate.test(code);
  }
  if (first is SingleCharacterParser && second is SingleCharacterParser) {
    return characterPredicateSubsumes(first.predicate, second.predicate);
  }
  if (second is SequentialParser && second.children.isNotEmpty) {
    return first.isEqualTo(second.children.first);
  }
  return false;
}

bool _startsWithIgnoreCase(String value, String prefix) {
  if (prefix.length > value.length) return false;
  for (var i = 0; i < prefix.length; i++) {
    final a = prefix.codeUnitAt(i);
    final b = value.codeUnitAt(i);
    if (a == b) continue;
    final lower = a | 0x20;
    if (0x61 <= lower && lower <= 0x7a && lower == (b | 0x20)) continue;
    return false;
  }
  return true;
}
