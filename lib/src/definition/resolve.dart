import 'package:meta/meta.dart';

import '../core/parser.dart';
import '../parser/combinator/settable.dart';
import '../parser/misc/label.dart';
import '../parser/utils/labeled.dart';
import '../parser/utils/resolvable.dart';
import 'internal/label.dart';
import 'reference.dart';

/// Callback invoked for each resolved [ResolvableParser] boundary during
/// [resolve], receiving the [source] reference and its dereferenced [target].
typedef ResolveWrapper = Parser<R> Function<R>(
  ResolvableParser<R> source,
  Parser<R> target,
);

/// Resolves all parser references reachable through [parser] in place.
///
/// Replaces all [ResolvableParser] instances (such as those created with
/// [ref0], [ref1], [ref2], ..., [undefined], or [SettableParser]) with their
/// target parsers directly so the resulting graph has no resolution
/// indirection overhead.
///
/// When [labeled] is `true`, resolved references are wrapped in a
/// [LabelParser] using derived reference names when available. When [wrap] is
/// provided, it is invoked for each resolved [ResolvableParser] boundary with
/// the dereferenced target parser.
@useResult
Parser<R> resolve<R>(
  Parser<R> parser, {
  bool labeled = false,
  ResolveWrapper? wrap,
}) {
  final effectiveWrap = switch ((labeled, wrap)) {
    (false, null) => null,
    (true, null) => _wrapWithLabel,
    (false, final wrapper?) => wrapper,
    (true, final wrapper?) => <T>(
      ResolvableParser<T> source,
      Parser<T> target,
    ) => wrapper<T>(source, _wrapWithLabel<T>(source, target)),
  };
  final mapping = <ResolvableParser<dynamic>, Parser>{};
  parser = _dereference(parser, mapping, effectiveWrap);
  final todo = <Parser>[parser];
  final seen = Set<Parser>.identity()..add(parser);
  final replacements = <(Parser, Parser, Parser)>[];
  while (todo.isNotEmpty) {
    final parent = todo.removeLast();
    for (var child in parent.children) {
      if (child is ResolvableParser) {
        final referenced = child.captureResultGeneric(
          <T>(p) => _dereference<T>(p, mapping, effectiveWrap),
        );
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

Parser<T> _wrapWithLabel<T>(ResolvableParser<T> source, Parser<T> target) {
  final name = defaultReferenceLabel(source);
  if (name == null) return target;
  if (target case LabeledParser(:final label) when label == name) {
    return target;
  }
  return target.captureResultGeneric(<S>(p) => p.labeled(name)) as Parser<T>;
}

// Dereferences and resolves a chain of `ResolvableParser` instances to their
// resolved counterpart.
//
// Throws a `StateError` if there is a directly cyclic dependency on itself.
Parser<R> _dereference<R>(
  Parser<R> parser,
  Map<ResolvableParser<dynamic>, Parser> mapping,
  ResolveWrapper? wrap,
) {
  if (parser is! ResolvableParser<R>) return parser;
  final cached = mapping[parser];
  if (cached != null) return cached as Parser<R>;
  final references = <ResolvableParser<R>>[];
  final seen = <ResolvableParser<R>>{};
  while (parser is ResolvableParser<R>) {
    final resolved = mapping[parser];
    if (resolved != null) {
      parser = resolved as Parser<R>;
      break;
    } else if (!seen.add(parser)) {
      throw StateError('Recursive references detected: $seen');
    }
    references.add(parser);
    parser = parser.resolve();
  }
  var resolved = parser;
  if (wrap == null) {
    for (final reference in references) {
      mapping[reference] = resolved;
    }
  } else {
    for (var i = references.length - 1; i >= 0; i--) {
      final reference = references[i];
      resolved = wrap<R>(reference, resolved);
      mapping[reference] = resolved;
    }
  }
  return resolved;
}
