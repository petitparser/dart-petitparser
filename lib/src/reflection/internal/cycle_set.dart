import '../../core/parser.dart';
import 'utilities.dart';

Map<Parser, List<Parser>> computeCycleSets({
  required Iterable<Parser> parsers,
  required Map<Parser, Set<Parser>> firstSets,
}) {
  var nextIndex = 0;
  final indices = <Parser, int>{};
  final lowlink = <Parser, int>{};
  final onStack = <Parser>{};
  final stack = <Parser>[];
  final cycleSets = <Parser, List<Parser>>{};

  void strongConnect(Parser node) {
    final nodeIndex = nextIndex++;
    indices[node] = nodeIndex;
    lowlink[node] = nodeIndex;
    stack.add(node);
    onStack.add(node);

    var hasSelfLoop = false;
    for (final child in computeCycleChildren(
      parser: node,
      firstSets: firstSets,
    )) {
      if (child == node) {
        hasSelfLoop = true;
      }
      if (!indices.containsKey(child)) {
        strongConnect(child);
        if (lowlink[child]! < lowlink[node]!) {
          lowlink[node] = lowlink[child]!;
        }
      } else if (onStack.contains(child)) {
        if (indices[child]! < lowlink[node]!) {
          lowlink[node] = indices[child]!;
        }
      }
    }

    if (lowlink[node] == nodeIndex) {
      final component = <Parser>[];
      while (true) {
        final member = stack.removeLast();
        onStack.remove(member);
        component.add(member);
        if (member == node) break;
      }
      final cycle = component.length > 1 || hasSelfLoop
          ? component.reversed.toList(growable: false)
          : const <Parser>[];
      for (final member in component) {
        cycleSets[member] = cycle;
      }
    }
  }

  for (final parser in parsers) {
    if (!indices.containsKey(parser)) {
      strongConnect(parser);
    }
  }
  return cycleSets;
}

List<Parser> computeCycleChildren({
  required Parser parser,
  required Map<Parser, Set<Parser>> firstSets,
}) {
  final steps = sequenceSteps(parser);
  if (steps != null) {
    final children = <Parser>[];
    for (final step in steps) {
      children.add(step.parser);
      if (!step.optional && !firstSets[step.parser]!.any(isNullable)) {
        break;
      }
    }
    return children;
  }
  return parser.children;
}
