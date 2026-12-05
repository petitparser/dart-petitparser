import 'dart:collection';

import 'package:meta/meta.dart';

import '../../core/parser.dart';
import '../path.dart';

@internal
Iterable<ParserPath> depthFirstSearch(
  Parser source,
  bool Function(ParserPath path) predicate,
) sync* {
  yield* _depthFirstSearch(ParserPath([source], []), predicate);
}

Iterable<ParserPath> _depthFirstSearch(
  ParserPath path,
  bool Function(ParserPath path) predicate,
) sync* {
  if (predicate(path)) {
    yield ParserPath(List.from(path.parsers), List.from(path.indexes));
  } else {
    final children = path.target.children;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (!path.parsers.contains(child)) {
        path.parsers.add(child);
        path.indexes.add(i);
        yield* _depthFirstSearch(path, predicate);
        path.parsers.removeLast();
        path.indexes.removeLast();
      }
    }
  }
}

@internal
ParserPath? breadthFirstSearch(
  Parser source,
  bool Function(ParserPath path) predicate,
) {
  final queue = Queue<ParserPath>.of([
    ParserPath([source], []),
  ]);
  while (queue.isNotEmpty) {
    final path = queue.removeFirst();
    if (predicate(path)) {
      return path;
    }
    final children = path.target.children;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (!path.parsers.contains(child)) {
        queue.add(ParserPath([...path.parsers, child], [...path.indexes, i]));
      }
    }
  }
  return null;
}

@internal
ParserPath? breadthFirstSearchTarget(
  Parser source,
  bool Function(Parser parser) predicate,
) {
  if (predicate(source)) {
    return ParserPath([source], []);
  }
  final queue = Queue<Parser>.of([source]);
  final parents = <Parser, ({Parser parent, int index})?>{source: null};
  while (queue.isNotEmpty) {
    final current = queue.removeFirst();
    final children = current.children;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (!parents.containsKey(child)) {
        parents[child] = (parent: current, index: i);
        if (predicate(child)) {
          final parsers = <Parser>[child];
          final indexes = <int>[];
          var node = child;
          var entry = parents[node];
          while (entry != null) {
            parsers.add(entry.parent);
            indexes.add(entry.index);
            node = entry.parent;
            entry = parents[node];
          }
          return ParserPath(
            parsers.reversed.toList(),
            indexes.reversed.toList(),
          );
        }
        queue.add(child);
      }
    }
  }
  return null;
}
