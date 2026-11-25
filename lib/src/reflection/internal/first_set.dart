import '../../core/parser.dart';
import 'utilities.dart';

Map<Parser, Set<Parser>> computeFirstSets({
  required Iterable<Parser> parsers,
  required Parser sentinel,
}) {
  final firstSets = {
    for (final parser in parsers)
      parser: {
        if (isTerminal(parser)) parser,
        if (isNullable(parser)) sentinel,
      },
  };
  var changed = false;
  do {
    changed = false;
    for (final parser in parsers) {
      changed |= expandFirstSet(
        parser: parser,
        firstSets: firstSets,
        sentinel: sentinel,
      );
    }
  } while (changed);
  return firstSets;
}

bool expandFirstSet({
  required Parser parser,
  required Map<Parser, Set<Parser>> firstSets,
  required Parser sentinel,
}) {
  var changed = false;
  final firstSet = firstSets[parser]!;
  final steps = sequenceSteps(parser);
  if (steps != null) {
    for (final step in steps) {
      final childFirst = firstSets[step.parser]!;
      changed |= addAllNonNullable(firstSet, childFirst);
      if (!step.optional && !childFirst.any(isNullable)) {
        return changed;
      }
    }
    changed |= firstSet.add(sentinel);
  } else {
    for (final child in parser.children) {
      changed |= addAll(firstSet, firstSets[child]!);
    }
  }
  return changed;
}
