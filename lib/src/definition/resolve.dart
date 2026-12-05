import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/combinator/settable.dart';
import '../parser/utils/resolvable.dart';
import 'reference.dart';

/// Resolves all parser references reachable through [parser] in place.
///
/// Replaces all [ResolvableParser] instances (such as those created with
/// [ref0], [ref1], [ref2], ..., [undefined], or [SettableParser]) with their
/// target parsers directly so the resulting graph has no resolution
/// indirection overhead.
@useResult
Parser<R> resolve<R>(Parser<R> parser) {
  final mapping = <ResolvableParser<dynamic>, Parser>{};
  parser = _dereference(parser, mapping);
  final todo = <Parser>[parser];
  final seen = Set<Parser>.identity()..add(parser);
  final replacements = <(Parser, Parser, Parser)>[];
  while (todo.isNotEmpty) {
    final parent = todo.removeLast();
    for (var child in parent.children) {
      if (child is ResolvableParser) {
        final referenced = _dereference(child, mapping);
        replacements.add((parent, child, referenced));
        child = referenced;
      }
      if (seen.add(child)) {
        todo.add(child);
      }
    }
  }
  for (final (parent, source, target) in replacements) {
    parent.replace(source, target);
  }
  return parser;
}

// Dereferences and resolves a chain of `ResolvableParser` instances to their
// resolved counterpart.
//
// Throws a `StateError` if there is a directly cyclic dependency on itself.
Parser<R> _dereference<R>(
  Parser<R> parser,
  Map<ResolvableParser<dynamic>, Parser> mapping,
) {
  if (parser is! ResolvableParser<R>) return parser;
  final cached = mapping[parser];
  if (cached != null) return cached as Parser<R>;
  final references = <ResolvableParser<R>>{};
  while (parser is ResolvableParser<R>) {
    final resolved = mapping[parser];
    if (resolved != null) {
      parser = resolved as Parser<R>;
      break;
    } else if (!references.add(parser)) {
      throw StateError('Recursive references detected: $references');
    }
    parser = parser.resolve();
  }
  for (final reference in references) {
    mapping[reference] = parser;
  }
  return parser;
}
