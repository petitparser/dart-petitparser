import 'dart:collection';
import 'dart:math' show max;

import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/action/cast.dart';
import '../parser/action/cast_list.dart';
import '../parser/action/constant.dart';
import '../parser/action/flatten.dart';
import '../parser/action/map.dart';
import '../parser/action/permute.dart';
import '../parser/action/pick.dart';
import '../parser/action/token.dart';
import '../parser/action/trim.dart';
import '../parser/combinator/and.dart';
import '../parser/combinator/choice.dart';
import '../parser/combinator/delegate.dart';
import '../parser/combinator/optional.dart';
import '../parser/combinator/settable.dart';
import '../parser/combinator/skip.dart';
import '../parser/misc/epsilon.dart';
import '../parser/misc/failure.dart';
import '../parser/misc/label.dart';
import '../parser/misc/position.dart';
import '../parser/predicate/string.dart';
import '../parser/repeater/character.dart';
import '../parser/repeater/limited.dart';
import '../parser/repeater/possessive.dart';
import '../parser/repeater/separated.dart';
import '../parser/utils/labeled.dart';
import '../parser/utils/resolvable.dart';
import '../parser/utils/sequential.dart';
import 'internal/cycle_set.dart';
import 'internal/first_set.dart';
import 'internal/follow_set.dart';
import 'internal/path.dart';
import 'iterable.dart';
import 'path.dart';

/// Helper to reflect on properties of a grammar.
final class Analyzer {
  /// Constructs an analyzer on the parser graph starting at [root].
  new(this.root);

  /// The start parser of analysis.
  final Parser root;

  /// The set of all parsers reachable from [root].
  Iterable<Parser> get parsers => _parsers;

  late final Set<Parser> _parsers = allParser(root).toSet();

  /// Returns a set of all deep children reachable from [parser].
  ///
  /// The returned set only includes the [parser] itself, if it is recursively
  /// calling itself.
  Set<Parser> allChildren(Parser parser) {
    assert(parsers.contains(parser), 'parser is not part of the analyzer');
    return _allChildren.putIfAbsent(
      parser,
      () => parser.children.fold(
        <Parser>{},
        (result, child) => result..addAll(allParser(child)),
      ),
    );
  }

  late final Map<Parser, Set<Parser>> _allChildren = {};

  /// Returns the shortest path from [source] that satisfies the given
  /// [predicate], if any.
  ParserPath? findPath(
    Parser source,
    bool Function(ParserPath path) predicate,
  ) {
    assert(parsers.contains(source), 'source is not part of the analyzer');
    return breadthFirstSearch(source, predicate);
  }

  /// Returns the shortest path from [source] to [target], if any.
  ParserPath? findPathTo(Parser source, Parser target) {
    assert(parsers.contains(source), 'source is not part of the analyzer');
    assert(parsers.contains(target), 'target is not part of the analyzer');
    return breadthFirstSearchTarget(source, (each) => each == target);
  }

  /// Returns all paths starting at [source] that satisfy the given [predicate].
  Iterable<ParserPath> findAllPaths(
    Parser source,
    bool Function(ParserPath path) predicate,
  ) {
    assert(parsers.contains(source), 'source is not part of the analyzer');
    return depthFirstSearch(source, predicate);
  }

  /// Returns all paths starting at [source] that end in [target].
  Iterable<ParserPath> findAllPathsTo(Parser source, Parser target) {
    assert(parsers.contains(target), 'target is not part of the analyzer');
    return findAllPaths(source, (path) => path.target == target);
  }

  /// Returns `true` if [parser] is transitively nullable, that is it can
  /// successfully parse nothing.
  bool isNullable(Parser parser) => _firstSets[parser]!.contains(sentinel);

  /// Returns `true` if [parser] succeeds on every input, that is it can
  /// never fail.
  ///
  /// This is stricter than [isNullable]: a parser can be nullable and still
  /// fail, for example a limited repeater whose limit does not match, or a
  /// `where` parser whose predicate rejects the parsed value. The analysis
  /// is conservative, so it may return `false` for parsers that happen to
  /// always succeed.
  bool isAlwaysSuccessful(Parser parser) {
    assert(parsers.contains(parser), 'parser is not part of the analyzer');
    return _alwaysSuccessful[parser]!;
  }

  late final Map<Parser, bool> _alwaysSuccessful = _computeAlwaysSuccessful();

  Map<Parser, bool> _computeAlwaysSuccessful() {
    final result = <Parser, bool>{for (final parser in _parsers) parser: false};
    var changed = true;
    while (changed) {
      changed = false;
      for (final parser in _parsers) {
        if (result[parser]!) continue;
        if (_isAlwaysSuccessful(parser, result)) {
          result[parser] = true;
          changed = true;
        }
      }
    }
    return result;
  }

  bool _isAlwaysSuccessful(Parser parser, Map<Parser, bool> known) {
    bool succeeds(Parser child) => known[child] ?? false;
    return switch (parser) {
      OptionalParser() || EpsilonParser() || PositionParser() => true,
      StringParser(literal: '') => true,
      RepeatingCharacterParser(min: 0) => true,
      PossessiveRepeatingParser(:final min, :final delegate) =>
        min == 0 || succeeds(delegate),
      SeparatedRepeatingParser(:final min, :final delegate, :final separator) =>
        min == 0 || (succeeds(delegate) && (min == 1 || succeeds(separator))),
      LimitedRepeatingParser(:final min, :final delegate, :final limit) =>
        succeeds(limit) && (min == 0 || succeeds(delegate)),
      ChoiceParser(:final children) => children.any(succeeds),
      // The trimmers are applied until they fail, so only the delegate
      // determines whether trimming succeeds.
      TrimmingParser(:final delegate) => succeeds(delegate),
      SkipParser(:final before, :final delegate, :final after) =>
        succeeds(before) && succeeds(delegate) && succeeds(after),
      // Only these delegate parsers are transparent: they succeed exactly
      // when their delegate does. Any other delegate parser (for example
      // a `where` predicate, a continuation handler, a negative lookahead,
      // or a custom subclass) can turn a delegate success into a failure,
      // so it is conservatively treated as not always successful.
      AndParser(:final delegate) => succeeds(delegate),
      CastParser(:final delegate) => succeeds(delegate),
      CastListParser(:final delegate) => succeeds(delegate),
      ConstantParser(:final delegate) => succeeds(delegate),
      FlattenParser(:final delegate) => succeeds(delegate),
      LabelParser(:final delegate) => succeeds(delegate),
      MapParser(:final delegate) => succeeds(delegate),
      PermuteParser(:final delegate) => succeeds(delegate),
      PickParser(:final delegate) => succeeds(delegate),
      SettableParser(:final delegate) => succeeds(delegate),
      TokenParser(:final delegate) => succeeds(delegate),
      DelegateParser() => false,
      SequentialParser() =>
        parser.children.isNotEmpty && parser.children.every(succeeds),
      _ => false,
    };
  }

  /// Returns the first-set of [parser].
  ///
  /// The first-set of a parser is the set of terminal parsers which can appear
  /// as the first element of any chain of parsers derivable from [parser].
  /// Includes [sentinel], if the set is nullable.
  Iterable<Parser> firstSet(Parser parser) => _firstSets[parser]!;

  late final Map<Parser, Set<Parser>> _firstSets = computeFirstSets(
    parsers: _parsers,
    sentinel: sentinel,
  );

  /// Returns the follow-set of a [parser].
  ///
  /// The follow-set of a parser is the set of terminal parsers that can
  /// appear immediately after [parser]. Includes [sentinel], if the parse can
  /// complete when starting at [root].
  Iterable<Parser> followSet(Parser parser) => _followSet[parser]!;

  late final Map<Parser, Set<Parser>> _followSet = computeFollowSets(
    root: root,
    parsers: _parsers,
    firstSets: _firstSets,
    sentinel: sentinel,
  );

  /// Returns the cycle-set of a [parser].
  Iterable<Parser> cycleSet(Parser parser) => _cycleSet[parser]!;

  late final Map<Parser, List<Parser>> _cycleSet = computeCycleSets(
    parsers: _parsers,
    firstSets: _firstSets,
  );

  /// Returns all parsers in this analyzer that are structurally equal to
  /// [parser], in traversal order.
  Iterable<Parser> equalParsers(Parser parser) {
    assert(parsers.contains(parser), 'parser is not part of the analyzer');
    return _duplicateParsers[parser] ?? [_parsers.lookup(parser)!];
  }

  late final Map<Parser, List<Parser>> _duplicateParsers = () {
    final buckets = LinkedHashMap<Parser, Object>(
      equals: (a, b) => a.isEqualTo(b),
      hashCode: _parserBucketHash,
    );
    for (final parser in _parsers) {
      final existing = buckets[parser];
      if (existing == null) {
        buckets[parser] = parser;
      } else if (existing is List<Parser>) {
        existing.add(parser);
      } else {
        buckets[parser] = <Parser>[existing as Parser, parser];
      }
    }
    final result = <Parser, List<Parser>>{};
    for (final value in buckets.values) {
      if (value is List<Parser>) {
        final immutable = List<Parser>.unmodifiable(value);
        for (final parser in immutable) {
          result[parser] = immutable;
        }
      }
    }
    return result;
  }();

  /// Returns the maximal duplicate equivalence classes whose local subtree size
  /// is at least [minSubtreeSize], keyed by each class's canonical (first)
  /// parser in traversal order.
  @internal
  Map<Parser, List<Parser>> maximalDuplicateGroups({
    required int minSubtreeSize,
  }) => _maximalDuplicates.putIfAbsent(
    minSubtreeSize,
    () => _computeMaximalDuplicateGroups(minSubtreeSize),
  );

  late final Map<int, Map<Parser, List<Parser>>> _maximalDuplicates = {};

  Map<Parser, List<Parser>> _computeMaximalDuplicateGroups(int minSubtreeSize) {
    final syntheticParsers = Set<Parser>.identity();
    for (final parser in _parsers) {
      if (parser case SkipParser(:final before, :final after)) {
        if (_isImplicitSkipEpsilon(before)) syntheticParsers.add(before);
        if (_isImplicitSkipEpsilon(after)) syntheticParsers.add(after);
      } else if (parser case SettableParser(
        delegate: final FailureParser delegate,
      )) {
        syntheticParsers.add(delegate);
      }
    }
    final seenGroups = Set<List<Parser>>.identity();
    final candidates = <({int order, int size, List<Parser> group})>[];
    var order = 0;
    for (final parser in _parsers) {
      if (parser is ResolvableParser) continue;
      final group = _duplicateParsers[parser];
      if (group == null || !seenGroups.add(group)) continue;
      final effectiveGroup = group.any(syntheticParsers.contains)
          ? List<Parser>.unmodifiable(
              group.where((each) => !syntheticParsers.contains(each)),
            )
          : group;
      if (effectiveGroup.length < 2) continue;
      final size = effectiveGroup.fold<int>(
        0,
        (best, each) => max(best, _localSubtreeSize(each)),
      );
      if (size >= minSubtreeSize) {
        candidates.add((order: order++, size: size, group: effectiveGroup));
      }
    }
    candidates.sort((a, b) {
      final bySize = b.size.compareTo(a.size);
      return bySize != 0 ? bySize : a.order.compareTo(b.order);
    });
    final coveredDescendants = Set<Parser>.identity();
    final result = <Parser, List<Parser>>{};
    for (final candidate in candidates) {
      final group = candidate.group;
      if (group.every(coveredDescendants.contains)) continue;
      result[group.first] = group;
      for (final instance in group) {
        _collectStrictLocalDescendants(instance, coveredDescendants);
      }
    }
    return result;
  }

  /// Parser used as a marker in [firstSet] and [followSet] computations.
  static final sentinel = EpsilonParser<void>(null);
}

bool _isImplicitSkipEpsilon(Parser parser) =>
    parser is EpsilonParser && parser.result == null;

int _parserBucketHash(Parser parser) {
  final children = parser.children;
  return children.isEmpty
      ? parser.equalHash
      : Object.hash(parser.equalHash, children.first.runtimeType);
}

int _localSubtreeSize(Parser root) {
  final visited = Set<Parser>.identity();
  final stack = <Parser>[root];
  var count = 0;
  while (stack.isNotEmpty) {
    final current = stack.removeLast();
    if (!visited.add(current)) continue;
    count++;
    if (!identical(current, root) && current is LabeledParser) continue;
    if (current case SkipParser(:final before, :final delegate, :final after)) {
      if (!_isImplicitSkipEpsilon(before)) stack.add(before);
      stack.add(delegate);
      if (!_isImplicitSkipEpsilon(after)) stack.add(after);
    } else if (current case SettableParser(delegate: FailureParser())) {
      continue;
    } else {
      stack.addAll(current.children);
    }
  }
  return count;
}

void _collectStrictLocalDescendants(Parser root, Set<Parser> out) {
  final visited = Set<Parser>.identity()..add(root);
  final stack = <Parser>[...root.children];
  while (stack.isNotEmpty) {
    final current = stack.removeLast();
    if (!visited.add(current)) continue;
    out.add(current);
    if (current is LabeledParser) continue;
    stack.addAll(current.children);
  }
}
