import 'dart:collection';

import '../../core/parser.dart';
import '../../parser/action/cast.dart';
import '../../parser/action/cast_list.dart';
import '../../parser/action/constant.dart';
import '../../parser/action/continuation.dart';
import '../../parser/action/flatten.dart';
import '../../parser/action/map.dart';
import '../../parser/action/permute.dart';
import '../../parser/action/pick.dart';
import '../../parser/action/token.dart';
import '../../parser/action/trim.dart';
import '../../parser/action/where.dart';
import '../../parser/combinator/and.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/combinator/not.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/combinator/skip.dart';
import '../../parser/misc/failure.dart';
import '../../parser/misc/newline.dart';
import '../../parser/predicate/character.dart';
import '../../parser/predicate/predicate.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/limited.dart';
import '../../parser/repeater/possessive.dart';
import '../../parser/repeater/repeating.dart';
import '../../parser/repeater/separated.dart';
import '../../parser/utils/labeled.dart';
import '../../parser/utils/resolvable.dart';
import '../../parser/utils/sequential.dart';
import '../analyzer.dart';
import '../linter.dart';
import 'character_predicate.dart';
import 'formatting.dart';

class CharacterRepeater extends LinterRule {
  const new() : super(LinterType.warning, 'Character repeater');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(delegate: final repeating)) {
      if (repeating case PossessiveRepeatingParser(delegate: final character)) {
        if (character case SingleCharacterParser()) {
          callback(
            LinterIssue(
              this,
              parser,
              'A flattened repeater ($repeating) that delegates to a character '
              'parser ($character) can be much more efficiently implemented '
              'using `starString`, `plusString`, `timesString`, or '
              '`repeatString` that directly returns the underlying String '
              'instead of an intermediate List.',
              related: List.unmodifiable([repeating, character]),
            ),
          );
        }
      }
    }
  }
}

class DuplicateParser extends LinterRule {
  /// Minimum local structural node count (counting each nested
  /// [LabeledParser] boundary as 1 atomic node) required to report a
  /// duplicate.
  static const defaultMinSubtreeSize = 4;

  /// Constructs a duplicate parser linter rule.
  const new({this.minSubtreeSize = defaultMinSubtreeSize})
    : assert(minSubtreeSize >= 1, 'minSubtreeSize must be at least 1'),
      super(LinterType.info, 'Duplicate parser');

  /// Minimum local subtree size required to report a duplicate parser.
  final int minSubtreeSize;

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final duplicates = analyzer.maximalDuplicateGroups(
      minSubtreeSize: minSubtreeSize,
    )[parser];
    if (duplicates != null) {
      callback(
        LinterIssue(
          this,
          parser,
          '${duplicates.length} instances of the same parser exist in this '
          'grammar. If possible, reuse the same parser instances to reduce '
          'memory footprint and increase performance.',
          related: List.unmodifiable(duplicates.skip(1)),
        ),
      );
    }
  }
}

class LeftRecursion extends LinterRule {
  const new() : super(LinterType.error, 'Left recursion');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final cycle = analyzer.cycleSet(parser);
    if (cycle.isNotEmpty) {
      callback(
        LinterIssue(
          this,
          parser,
          'The parsers directly or indirectly refers to itself without '
          'consuming input:\n'
          '${formatIterable(cycle, offset: 1)}\n'
          'This causes an infinite loop when parsing.',
          related: List.unmodifiable(cycle),
        ),
      );
    }
  }
}

class NestedChoice extends LinterRule {
  const new() : super(LinterType.info, 'Nested choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length; i++) {
        final child = children[i];
        if (child case ChoiceParser()) {
          callback(
            LinterIssue(
              this,
              parser,
              'The choice at index $i is another choice ($child) that adds '
              'unnecessary overhead that can be avoided by flattening it into '
              'the parent.',
              related: List.unmodifiable([child]),
              indexes: List.unmodifiable([i]),
            ),
          );
        }
      }
    }
  }
}

class NullableLimit extends LinterRule {
  const new() : super(LinterType.warning, 'Nullable limit');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case LimitedRepeatingParser(:final limit)
        when analyzer.isNullable(limit)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A limited repeating parser with a nullable limit ($limit) matches '
          'the limit immediately without consuming elements.',
          related: List.unmodifiable([limit]),
        ),
      );
    }
  }
}

class NullableLookahead extends LinterRule {
  const new() : super(LinterType.warning, 'Nullable lookahead');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case AndParser(:final delegate)
        when analyzer.isNullable(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A positive lookahead delegating to a nullable parser ($delegate) '
          'always succeeds.',
          related: List.unmodifiable([delegate]),
        ),
      );
    } else if (parser case NotParser(:final delegate)
        when analyzer.isNullable(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A negative lookahead delegating to a nullable parser ($delegate) '
          'always fails.',
          related: List.unmodifiable([delegate]),
        ),
      );
    }
  }
}

class NullableRepeater extends LinterRule {
  const new() : super(LinterType.error, 'Nullable repeater');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser is RepeatingParser && analyzer.isNullable(parser.delegate)) {
      // Separated repeating parsers are fine, unless separator is nullable.
      if (parser is SeparatedRepeatingParser &&
          !analyzer.isNullable(parser.separator)) {
        return;
      }
      callback(
        LinterIssue(
          this,
          parser,
          'A repeater that delegates to a nullable parser causes an infinite '
          'loop when parsing.',
          related: List.unmodifiable([parser.delegate]),
        ),
      );
    } else if (parser is TrimmingParser) {
      final leftNullable = analyzer.isNullable(parser.left);
      final rightNullable = analyzer.isNullable(parser.right);
      if (leftNullable || rightNullable) {
        callback(
          LinterIssue(
            this,
            parser,
            'A trimming parser with a nullable trimmer causes an infinite '
            'loop when parsing.',
            related: List.unmodifiable([
              if (leftNullable) parser.left,
              if (rightNullable && !identical(parser.left, parser.right))
                parser.right,
            ]),
          ),
        );
      }
    }
  }
}

class OverlappingChoice extends LinterRule {
  const new() : super(LinterType.info, 'Overlapping choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      // Stop at the first nullable branch (later branches are unreachable).
      var activeLimit = children.length;
      for (var i = 0; i < children.length - 1; i++) {
        if (analyzer.isNullable(children[i])) {
          activeLimit = i + 1;
          break;
        }
      }
      final reported = <int>{};
      for (var i = 0; i < activeLimit; i++) {
        final branchI = children[i];
        if (branchI is! SequentialParser || branchI.children.isEmpty) {
          continue;
        }
        final headI = branchI.children.first;
        for (var j = i + 1; j < activeLimit; j++) {
          if (reported.contains(j)) continue;
          final branchJ = children[j];
          if (branchJ is! SequentialParser || branchJ.children.isEmpty) {
            continue;
          }
          if (branchI.isEqualTo(branchJ)) continue;
          if (!analyzer.isNullable(branchI) &&
              ShadowedChoice._isShadowed(branchI, branchJ)) {
            continue;
          }
          if (headI.isEqualTo(branchJ.children.first)) {
            reported.add(j);
            callback(
              LinterIssue(
                this,
                parser,
                'The choices at index $i and $j share the same leading '
                'prefix ($headI), which can be an indication of an '
                'inefficient grammar. If possible, try extracting the '
                'common prefix from choices.',
                related: List.unmodifiable([branchI, branchJ]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }
}

class RepeatedChoice extends LinterRule {
  const new() : super(LinterType.warning, 'Repeated choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length; i++) {
        for (var j = i + 1; j < children.length; j++) {
          if (children[i].isEqualTo(children[j])) {
            callback(
              LinterIssue(
                this,
                parser,
                'The choices at index $i and $j are identical:\n'
                ' $i: ${children[i]}\n'
                ' $j: ${children[j]}\n'
                'The second choice can never succeed and can therefore be '
                'removed.',
                related: List.unmodifiable([children[i], children[j]]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }
}

class ShadowedChoice extends LinterRule {
  const new() : super(LinterType.warning, 'Shadowed choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length; i++) {
        final first = children[i];
        if (analyzer.isNullable(first)) continue;
        for (var j = i + 1; j < children.length; j++) {
          final second = children[j];
          if (first.isEqualTo(second)) continue;
          if (_isShadowed(first, second)) {
            callback(
              LinterIssue(
                this,
                parser,
                'The choice at index $i ($first) shadows index $j ($second), '
                'so the later choice can never match. Reorder the more '
                'specific choice first.',
                related: List.unmodifiable([first, second]),
                indexes: List.unmodifiable([i, j]),
              ),
            );
          }
        }
      }
    }
  }

  static bool _isShadowed(Parser first, Parser second) {
    if (first is StringIgnoreCaseParser && second is StringParser) {
      return _startsWithIgnoreCase(second.literal, first.literal);
    }
    if (first is StringParser && second is StringParser) {
      return second is! StringIgnoreCaseParser &&
          second.literal.startsWith(first.literal);
    }
    if (first is SingleCharacterParser &&
        second is StringParser &&
        second.literal.isNotEmpty) {
      final code = second.literal.codeUnitAt(0);
      if (second is StringIgnoreCaseParser) {
        final lower = code | 0x20;
        if (0x61 <= lower && lower <= 0x7a) {
          return first.predicate.test(lower) &&
              first.predicate.test(lower & ~0x20);
        }
      }
      return first.predicate.test(code);
    }
    if (first is SingleCharacterParser && second is SingleCharacterParser) {
      return characterPredicateSubsumes(first.predicate, second.predicate);
    }
    if (second is SequentialParser && second.children.isNotEmpty) {
      return first.isEqualTo(second.children.first);
    }
    return false;
  }

  static bool _startsWithIgnoreCase(String value, String prefix) {
    if (prefix.length > value.length) return false;
    for (var i = 0; i < prefix.length; i++) {
      final a = prefix.codeUnitAt(i);
      final b = value.codeUnitAt(i);
      if (a == b) continue;
      final lower = a | 0x20;
      if (0x61 <= lower && lower <= 0x7a && lower == (b | 0x20)) continue;
      return false;
    }
    return true;
  }
}

class UnnecessaryFlatten extends LinterRule {
  const new() : super(LinterType.warning, 'Unnecessary flatten');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(message: null, delegate: final delegate)) {
      if (delegate is! LabeledParser &&
          (delegate is CharacterParser ||
              delegate is FlattenParser ||
              delegate is NewlineParser ||
              delegate is PredicateParser ||
              delegate is StringParser ||
              delegate is RepeatingCharacterParser)) {
        callback(
          LinterIssue(
            this,
            parser,
            'A flatten parser delegating to a parser ($delegate) that is '
            'returning the accepted input string adds unnecessary overhead and '
            'can be removed.',
            related: List.unmodifiable([delegate]),
          ),
        );
      }
    }
  }
}

class UnnecessaryResolvable extends LinterRule {
  const new() : super(LinterType.warning, 'Unnecessary resolvable');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ResolvableParser()) {
      callback(
        LinterIssue(
          this,
          parser,
          'Resolvable parsers are used during construction of recursive '
          'grammars. While they typically dispatch to their delegate, '
          'they add unnecessary overhead and can be avoided by removing '
          'them before parsing using `resolve(parser)`.',
        ),
      );
    }
  }
}

class UnmergedCharacterChoice extends LinterRule {
  const new() : super(LinterType.info, 'Unmerged character choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      var start = -1;
      for (var i = 0; i <= children.length; i++) {
        final isMergeable =
            i < children.length &&
            children[i] is SingleCharacterParser &&
            characterPredicateRanges(
                  (children[i] as SingleCharacterParser).predicate,
                ) !=
                null;
        if (isMergeable) {
          if (start < 0) start = i;
        } else if (start >= 0) {
          if (i - start >= 2) {
            callback(
              LinterIssue(
                this,
                parser,
                'The adjacent character choices from index $start to ${i - 1} '
                'can be combined into a single character predicate or merged '
                'with `optimize()`.',
                related: List.unmodifiable(children.sublist(start, i)),
                indexes: List.unmodifiable([for (var k = start; k < i; k++) k]),
              ),
            );
          }
          start = -1;
        }
      }
    }
  }
}

class UnoptimizedFlatten extends LinterRule {
  const new() : super(LinterType.info, 'Unoptimized flatten');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case FlattenParser(message: null)) {
      callback(
        LinterIssue(
          this,
          parser,
          'A flatten parser without an error message is unable to switch '
          'to the fast parsing mode. This can lead to inefficient parsers '
          'and can usually easily fixed by providing an error message '
          'that should be used in case the delegate fails to parse.',
        ),
      );
    }
  }
}

class UnreachableChoice extends LinterRule {
  const new() : super(LinterType.warning, 'Unreachable choice');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case ChoiceParser(children: final children)) {
      for (var i = 0; i < children.length - 1; i++) {
        if (analyzer.isNullable(children[i])) {
          callback(
            LinterIssue(
              this,
              parser,
              'The choice at index $i is nullable:\n'
              ' $i: ${children[i]}\n'
              'thus the choices after that can never be reached and can be '
              'removed:\n'
              '${formatIterable(children.sublist(i + 1), offset: i + 1)}',
              related: List.unmodifiable(children.sublist(i)),
              indexes: List.unmodifiable([
                for (var k = i; k < children.length; k++) k,
              ]),
            ),
          );
        }
      }
    }
  }
}

class UnreachableOptional extends LinterRule {
  const new() : super(LinterType.warning, 'Unreachable optional');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case OptionalParser(:final delegate)
        when analyzer.isNullable(delegate)) {
      callback(
        LinterIssue(
          this,
          parser,
          'An optional parser delegating to a nullable parser ($delegate) '
          'never fails, so the optional wrapper is redundant.',
          related: List.unmodifiable([delegate]),
        ),
      );
    }
  }
}

class UnresolvedSettable extends LinterRule {
  const new() : super(LinterType.error, 'Unresolved settable');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    if (parser case SettableParser(delegate: FailureParser())) {
      callback(
        LinterIssue(
          this,
          parser,
          'This error is typically a bug in the code where a recursive '
          'grammar was created with `undefined()` that has not been '
          'resolved.',
        ),
      );
    }
  }
}

class UnusedResult extends LinterRule {
  const new() : super(LinterType.info, 'Unused result');

  @override
  void run(Analyzer analyzer, Parser parser, LinterCallback callback) {
    final roots = switch (parser) {
      FlattenParser(:final delegate) => [delegate],
      TrimmingParser(:final left, :final right) => [left, right],
      SkipParser(:final before, :final after) => [before, after],
      NotParser(:final delegate) => [delegate],
      ConstantParser(:final delegate) => [delegate],
      _ => null,
    };
    if (roots == null) return;

    final discarded = <Parser>[];
    final visited = Set<Parser>.identity()..add(parser);
    final parents = Map<Parser, Parser?>.identity();
    final queue = Queue<Parser>();
    for (final root in roots) {
      if (visited.add(root)) {
        parents[root] = null;
        queue.add(root);
      }
    }

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (_isBoundary(current)) continue;
      if (isResultProducing(current)) {
        discarded.add(current);
        continue;
      }
      for (final child in current.children) {
        if (visited.add(child)) {
          parents[child] = current;
          queue.add(child);
        }
      }
    }

    if (discarded.isNotEmpty) {
      final path = <Parser>[];
      Parser? node = discarded.first;
      while (node != null) {
        path.add(node);
        node = parents[node];
      }
      path.add(parser);
      callback(
        LinterIssue(
          this,
          parser,
          'This parser discards the result of its discarded sub-parsers, yet '
          'indirectly refers to one or more parsers that explicitly produce '
          'a result which is then ignored:\n'
          '${formatIterable(path.reversed, offset: 1)}\n'
          'This might point to an inefficient grammar or a possible bug.',
          related: List.unmodifiable(discarded),
        ),
      );
    }
  }

  bool _isBoundary(Parser parser) =>
      parser is LabeledParser ||
      parser is WhereParser ||
      (parser is MapParser && parser.hasSideEffects) ||
      parser is ContinuationParser;

  bool isResultProducing(Parser parser) =>
      parser is CastParser ||
      parser is CastListParser ||
      parser is ConstantParser ||
      parser is FlattenParser ||
      (parser is MapParser && !parser.hasSideEffects) ||
      parser is PermuteParser ||
      parser is PickParser ||
      parser is TokenParser;
}
