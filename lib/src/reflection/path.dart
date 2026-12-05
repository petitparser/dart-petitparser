import '../core/parser.dart';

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
}
