import '../../core/parser.dart';
import '../../parser/action/map.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/combinator/sequence.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/repeater/possessive.dart';
import '../../parser/repeater/separated.dart';
import '../../parser/utils/separated_list.dart';
import '../../reflection/iterable.dart';
import '../group.dart';
import 'result.dart';
import 'utils.dart';

// Builds a stratified expression parser from `[wrappers, primitives]` up
// through each group's `prefix -> postfix -> right -> left -> optional` tiers.
//
// Infix (`right` and `left`) groups with strictly lower prefix groups append
// an optional `seq2(operator, lowerPrefix).optional()` tail so asymmetric
// expressions like `-2 ^ 2 = -(2 ^ 2)` and `2 ^ -2 ^ 3 = 2 ^ (-(2 ^ 3))`
// parse without pushing lower prefixes down to the base choice, which would
// leak them onto the left-hand side of tighter operators and break strict
// stratification and overlapping-primitive compatibility.
//
// Contiguous infix groups above the same lower prefix set share a temporary
// `SettableParser` placeholder resolved to strict (`.plus()`) prefix parsers
// in outer-to-inner group order. Finally, `_rewire` sets `loopback` and the
// temporary placeholders to detach any stale graph from prior `build()` calls,
// collects parent links via `allParser`, copies only dependent parsers via a
// backward BFS so repeated `build()` calls stay independent, and replaces all
// placeholders with their final targets, leaving zero `SettableParser` nodes.
Parser<T> buildExpression<T>({
  required SettableParser<T> loopback,
  required List<Parser<T>> primitives,
  required List<Parser<T>> wrappers,
  required List<ExpressionGroup<T>> groups,
}) {
  assert(primitives.isNotEmpty, 'At least one primitive parser expected');

  // Create shared placeholders for infix groups that have strictly lower
  // prefix groups, allowing expressions like `2 ^ -3` and `2 ^ -2 ^ 3` while
  // keeping every group strictly stratified.
  final placeholders = List<SettableParser<T>?>.filled(groups.length, null);
  SettableParser<T>? currentPlaceholder;
  var hasLowerPrefix = false;
  for (var i = groups.length - 1; i >= 0; i--) {
    final group = groups[i];
    if (hasLowerPrefix && (group.rights.isNotEmpty || group.lefts.isNotEmpty)) {
      currentPlaceholder ??= undefined<T>();
      placeholders[i] = currentPlaceholder;
    }
    if (group.prefixes.isNotEmpty) {
      hasLowerPrefix = true;
      currentPlaceholder = null;
    }
  }

  var hasHigherInfix = false;
  var parser = buildChoice([...wrappers, ...primitives]);
  final strictPrefixes = List<Parser<T>?>.filled(groups.length, null);
  for (var i = 0; i < groups.length; i++) {
    final placeholder = placeholders[i];
    final built = _buildGroup(
      groups[i],
      parser,
      lowerPrefix: placeholder,
      buildStrictPrefix: hasHigherInfix,
    );
    parser = built.parser;
    strictPrefixes[i] = built.strictPrefix;
    if (placeholder != null) {
      hasHigherInfix = true;
    }
  }

  // Resolve each placeholder to the choice of strictly lower prefix parsers
  // in outer-to-inner order (preserving inter-group prefix precedence).
  final placeholderTargets = Map<SettableParser<T>, Parser<T>>.identity();
  final lower = <Parser<T>>[];
  for (var i = groups.length - 1; i >= 0; i--) {
    final placeholder = placeholders[i];
    if (placeholder != null && !placeholderTargets.containsKey(placeholder)) {
      placeholderTargets[placeholder] = buildChoice<T>(lower);
    }
    final strictPrefix = strictPrefixes[i];
    if (strictPrefix != null) {
      lower.add(strictPrefix);
    }
  }

  final result = _rewire(parser, loopback, placeholderTargets);
  // Also update the `loopback` parser, just in case somebody keeps a
  // reference to it (not that anybody should do that).
  loopback.set(result);
  return result;
}

({Parser<T> parser, Parser<T>? strictPrefix}) _buildGroup<T>(
  ExpressionGroup<T> group,
  Parser<T> inner, {
  Parser<T>? lowerPrefix,
  bool buildStrictPrefix = false,
}) {
  final prefix = group.prefixes.isEmpty ? null : buildChoice(group.prefixes);
  final strictPrefix = buildStrictPrefix && prefix != null
      ? seq2(prefix.plus(), inner).map2(_foldPrefix)
      : null;
  final prefixed = prefix == null
      ? inner
      : seq2(prefix.star(), inner).map2(_foldPrefix);
  final parser = _buildOptional(
    group.optionalValue,
    _buildLeft(
      group.lefts,
      _buildRight(
        group.rights,
        _buildPostfix(group.postfixes, prefixed),
        lowerPrefix,
      ),
      lowerPrefix,
    ),
  );
  return (parser: parser, strictPrefix: strictPrefix);
}

Parser<T> _buildPostfix<T>(
  List<Parser<ExpressionResultPostfix<T, void>>> postfixes,
  Parser<T> inner,
) => postfixes.isEmpty
    ? inner
    : seq2(inner, buildChoice(postfixes).star()).map2(_foldPostfix);

Parser<T> _buildRight<T>(
  List<Parser<ExpressionResultInfix<T, void>>> rights,
  Parser<T> inner,
  Parser<T>? lowerPrefix,
) {
  if (rights.isEmpty) return inner;
  final operator = buildChoice(rights);
  final head = inner.plusSeparated(operator);
  return lowerPrefix == null
      ? head.map(_foldRight)
      : seq2(
          head,
          seq2(operator, lowerPrefix)
              .map2((operator, right) => (operator: operator, right: right))
              .optional(),
        ).map2(_foldRight);
}

Parser<T> _buildLeft<T>(
  List<Parser<ExpressionResultInfix<T, void>>> lefts,
  Parser<T> inner,
  Parser<T>? lowerPrefix,
) {
  if (lefts.isEmpty) return inner;
  final operator = buildChoice(lefts);
  final head = inner.plusSeparated(operator);
  return lowerPrefix == null
      ? head.map(_foldLeft)
      : seq2(
          head,
          seq2(operator, lowerPrefix)
              .map2((operator, right) => (operator: operator, right: right))
              .optional(),
        ).map2(_foldLeft);
}

Parser<T> _buildOptional<T>(({T value})? optionalValue, Parser<T> inner) =>
    optionalValue == null ? inner : inner.optionalWith(optionalValue.value);

T _foldPrefix<T>(List<ExpressionResultPrefix<T, void>> prefix, T value) {
  var result = value;
  for (var i = prefix.length - 1; i >= 0; i--) {
    result = prefix[i].call(result);
  }
  return result;
}

T _foldPostfix<T>(T value, List<ExpressionResultPostfix<T, void>> postfix) {
  var result = value;
  for (final each in postfix) {
    result = each.call(result);
  }
  return result;
}

T _foldRight<T>(
  SeparatedList<T, ExpressionResultInfix<T, void>> sequence, [
  ({ExpressionResultInfix<T, void> operator, T right})? tail,
]) {
  var result = sequence.elements.last;
  if (tail != null) {
    result = tail.operator.call(result, tail.right);
  }
  for (var i = sequence.separators.length - 1; i >= 0; i--) {
    result = sequence.separators[i].call(sequence.elements[i], result);
  }
  return result;
}

T _foldLeft<T>(
  SeparatedList<T, ExpressionResultInfix<T, void>> sequence, [
  ({ExpressionResultInfix<T, void> operator, T right})? tail,
]) {
  var result = sequence.elements.first;
  for (var i = 0; i < sequence.separators.length; i++) {
    result = sequence.separators[i].call(result, sequence.elements[i + 1]);
  }
  if (tail != null) {
    result = tail.operator.call(result, tail.right);
  }
  return result;
}

// Rewires `loopback` to `result` and each temporary placeholder to its
// resolved target, copying only parsers that transitively depend on them so
// repeated `build()` calls remain independent without copying leaves,
// unresolved `ReferenceParser`s, or walking stale `loopback` targets.
Parser<T> _rewire<T>(
  Parser<T> parser,
  SettableParser<T> loopback,
  Map<SettableParser<T>, Parser<T>> placeholderTargets,
) {
  final replacements = Map<Parser, Parser<T>>.identity()
    ..[loopback] = parser
    ..addAll(placeholderTargets);
  loopback.set(parser);
  for (final entry in placeholderTargets.entries) {
    entry.key.set(entry.value);
  }

  final parents = Map<Parser, List<Parser>>.identity();
  for (final node in allParser(parser)) {
    if (replacements.containsKey(node)) continue;
    for (final child in node.children) {
      (parents[child] ??= []).add(node);
    }
  }

  final mapping = Map<Parser, Parser>.identity();
  final queue = <Parser>[
    for (final placeholder in replacements.keys)
      if (parents.containsKey(placeholder)) placeholder,
  ];
  for (var i = 0; i < queue.length; i++) {
    final nodeParents = parents[queue[i]];
    if (nodeParents == null) continue;
    for (final parent in nodeParents) {
      if (!mapping.containsKey(parent)) {
        mapping[parent] = parent.copy();
        queue.add(parent);
      }
    }
  }

  final result = (mapping[parser] ?? parser) as Parser<T>;
  for (final copy in mapping.values) {
    for (final child in copy.children) {
      final target = replacements[child];
      final replacement = target != null
          ? (mapping[target] ?? target)
          : mapping[child];
      if (replacement != null) {
        copy.replace(child, replacement);
      }
    }
  }
  return result;
}
