import 'dart:collection';

import 'package:meta/meta.dart';

import '../../core/parser.dart';

/// A continuous path through the parser graph.
final class ParserPath {
  /// Constructs a path from a list of parsers and indexes.
  new(this.parsers, this.indexes)
    : assert(parsers.isNotEmpty, 'parsers cannot be empty'),
      assert(indexes.length == parsers.length - 1, 'indexes wrong size'),
      assert(
        (() {
          for (var i = 0; i < indexes.length; i++) {
            if (parsers[i].children[indexes[i]] != parsers[i + 1]) {
              return false;
            }
          }
          return true;
        })(),
        'indexes invalid',
      );

  /// The non-empty list of parsers in this path.
  final List<Parser> parsers;

  /// The parser where this path starts.
  Parser get source => parsers.first;

  /// The parser where this path ends.
  Parser get target => parsers.last;

  /// The number of parsers in this path.
  int get length => parsers.length;

  /// The child-indexes that navigate from one parser to the next one.
  ///
  /// This collection contains one element less than the number of parsers in
  /// the path.
  final List<int> indexes;

  void _push(Parser parser, int index) {
    parsers.add(parser);
    indexes.add(index);
  }

  void _pop() {
    parsers.removeLast();
    indexes.removeLast();
  }
}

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
        path._push(child, i);
        yield* _depthFirstSearch(path, predicate);
        path._pop();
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
  final parents = <Parser, (Parser parent, int index)?>{source: null};
  while (queue.isNotEmpty) {
    final current = queue.removeFirst();
    final children = current.children;
    for (var i = 0; i < children.length; i++) {
      final child = children[i];
      if (!parents.containsKey(child)) {
        parents[child] = (current, i);
        if (predicate(child)) {
          final parsers = <Parser>[child];
          final indexes = <int>[];
          var node = child;
          var entry = parents[node];
          while (entry != null) {
            final (parent, index) = entry;
            parsers.add(parent);
            indexes.add(index);
            node = parent;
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
