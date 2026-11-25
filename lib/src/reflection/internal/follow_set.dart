import '../../core/parser.dart';
import 'utilities.dart';

Map<Parser, Set<Parser>> computeFollowSets({
  required Parser root,
  required Iterable<Parser> parsers,
  required Map<Parser, Set<Parser>> firstSets,
  required Parser sentinel,
}) {
  final followSets = {
    for (final parser in parsers) parser: {if (parser == root) sentinel},
  };
  var changed = false;
  do {
    changed = false;
    for (final parser in parsers) {
      changed |= expandFollowSet(
        parser: parser,
        followSets: followSets,
        firstSets: firstSets,
      );
    }
  } while (changed);
  return followSets;
}

bool expandFollowSet({
  required Parser parser,
  required Map<Parser, Set<Parser>> followSets,
  required Map<Parser, Set<Parser>> firstSets,
}) {
  final steps = followSteps(parser);
  if (steps != null) {
    return expandFollowSetOfSequence(
      parser: parser,
      steps: steps,
      followSets: followSets,
      firstSets: firstSets,
    );
  }
  var changed = false;
  for (final child in parser.children) {
    changed |= addAll(followSets[child]!, followSets[parser]!);
  }
  return changed;
}

bool expandFollowSetOfSequence({
  required Parser parser,
  required List<SequenceStep> steps,
  required Map<Parser, Set<Parser>> followSets,
  required Map<Parser, Set<Parser>> firstSets,
}) {
  var changed = false;
  for (var i = 0; i < steps.length; i++) {
    final follow = followSets[steps[i].parser]!;
    var j = i + 1;
    for (; j < steps.length; j++) {
      final nextFirst = firstSets[steps[j].parser]!;
      changed |= addAllNonNullable(follow, nextFirst);
      if (!steps[j].optional && !nextFirst.any(isNullable)) {
        break;
      }
    }
    if (j == steps.length) {
      changed |= addAll(follow, followSets[parser]!);
    }
  }
  return changed;
}
