import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/action/trim.dart';
import '../../parser/character/predicate/char.dart';
import '../../parser/character/utils/optimize.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/combinator/optional.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/combinator/skip.dart';
import '../../parser/misc/epsilon.dart';
import '../../parser/misc/label.dart';
import '../../parser/misc/newline.dart';
import '../../parser/predicate/character.dart';
import '../../parser/predicate/predicate.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/predicate/string.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/possessive.dart';
import '../../parser/utils/failure_joiner.dart';
import '../../parser/utils/sequential.dart';
import '../analyzer.dart';
import '../optimize.dart';
import 'character_predicate.dart';

class CharacterRepeater extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case FlattenParser(
      message: final message,
      delegate: final repeating,
    )) {
      if (repeating case PossessiveRepeatingParser<String>(
        delegate: final character,
      )) {
        if (character case SingleCharacterParser()
            when message == null || repeating.min <= 1) {
          replace(
            parser,
            RepeatingCharacterParser(
              character.predicate,
              message ?? character.message,
              repeating.min,
              repeating.max,
            ) as Parser<R>,
          );
        }
      }
    }
  }
}

class FlattenChoice extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is ChoiceParser<R>) {
      final visited = <Parser>{parser};
      final children = <Parser<R>>[];
      if (_flatten(parser, parser.failureJoiner, visited, children)) {
        replace(
          parser,
          children.toChoiceParser(failureJoiner: parser.failureJoiner),
        );
      }
    }
  }

  bool _flatten<R>(
    ChoiceParser<R> choice,
    FailureJoiner failureJoiner,
    Set<Parser> visited,
    List<Parser<R>> output,
  ) {
    var flattened = false;
    for (final child in choice.children) {
      if (child is ChoiceParser<R> &&
          child.failureJoiner == failureJoiner &&
          visited.add(child)) {
        flattened = true;
        _flatten(child, failureJoiner, visited, output);
      } else {
        output.add(child);
      }
    }
    return flattened;
  }
}

class MergeCharacterChoice extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case final ChoiceParser<String> choice
        when choice.failureJoiner == selectFirst ||
            choice.failureJoiner == selectLast ||
            choice.failureJoiner == selectFarthest) {
      final merged = <Parser<String>>[];
      final run = <SingleCharacterParser>[];
      var hasMerged = false;

      void flushRun() {
        if (run.length == 1) {
          merged.add(run.single);
        } else if (run.length >= 2) {
          hasMerged = true;
          final ranges = [
            for (final item in run)
              ...characterPredicateRanges(item.predicate)!,
          ];
          final message = choice.failureJoiner == selectFirst
              ? run.first.message
              : run.last.message;
          merged.add(
            SingleCharacterParser(
              optimizedRanges(ranges, unicode: false),
              message,
            ),
          );
        }
        run.clear();
      }

      for (final child in choice.children) {
        if (child is SingleCharacterParser &&
            characterPredicateRanges(child.predicate) != null) {
          run.add(child);
        } else {
          flushRun();
          merged.add(child);
        }
      }
      flushRun();

      if (hasMerged) {
        replace(
          parser,
          (merged.length == 1
                  ? merged.single
                  : merged.toChoiceParser(failureJoiner: choice.failureJoiner))
              as Parser<R>,
        );
      }
    }
  }
}

class MergeStringSequence extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser
        case FlattenParser(message: final message?, delegate: final delegate)
        when delegate is SequentialParser && delegate.children.length >= 2) {
      final buffer = StringBuffer();
      for (final child in delegate.children) {
        if (child case SingleCharacterParser(
          predicate: SingleCharPredicate(:final charCode),
        )) {
          buffer.writeCharCode(charCode);
        } else if (child is StringParser && child is! StringIgnoreCaseParser) {
          buffer.write(child.literal);
        } else {
          return;
        }
      }
      replace(parser, StringParser(buffer.toString(), message) as Parser<R>);
    }
  }
}

class PruneChoice extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is ChoiceParser<R>) {
      final pruned = <Parser<R>>[];
      for (final child in parser.children) {
        if (parser.failureJoiner != selectFarthestJoined &&
            pruned.any(child.isEqualTo)) {
          continue;
        }
        pruned.add(child);
        if (analyzer.isNullable(child)) {
          break;
        }
      }
      if (pruned.length == 1) {
        replace(parser, pruned.single);
      } else if (pruned.length < parser.children.length) {
        replace(
          parser,
          pruned.toChoiceParser(failureJoiner: parser.failureJoiner),
        );
      }
    }
  }
}

class RemoveDelegate extends OptimizeRule {
  const new({this.preserveLabels = false});

  /// Whether to keep [LabelParser] wrappers intact.
  final bool preserveLabels;

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    final first = _unwrap<R>(parser);
    if (first == null) return;
    var target = first;
    final seen = <Parser<R>>{parser};
    while (seen.add(target)) {
      final next = _unwrap<R>(target);
      if (next == null) break;
      target = next;
    }
    if (target != parser) {
      replace(parser, target);
    }
  }

  Parser<R>? _unwrap<R>(Parser parser) {
    if (parser is SettableParser<R>) return parser.delegate;
    if (!preserveLabels && parser is LabelParser<R>) return parser.delegate;
    return null;
  }
}

class RemoveDuplicate extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    final other = analyzer.equalParsers(parser).first;
    if (parser != other) {
      replace(parser, other as Parser<R>);
    }
  }
}

class RemoveUnnecessaryFlatten extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case FlattenParser(message: null, :final delegate)) {
      if (delegate is CharacterParser ||
          delegate is FlattenParser ||
          delegate is NewlineParser ||
          delegate is PredicateParser ||
          delegate is StringParser ||
          delegate is RepeatingCharacterParser) {
        replace(parser, delegate as Parser<R>);
      }
    } else if (parser case FlattenParser(
      message: final message?,
      delegate: FlattenParser(:final delegate),
    )) {
      replace(parser, delegate.flatten(message: message) as Parser<R>);
    }
  }
}

class SimplifyCombinators extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser case OptionalParser(:final Parser<R> delegate)
        when analyzer.isNullable(delegate)) {
      replace(parser, delegate);
    } else if (parser case SkipParser<R>(
      before: EpsilonParser(),
      :final delegate,
      after: EpsilonParser(),
    )) {
      replace(parser, delegate);
    } else if (parser
        case TrimmingParser<R>(
          left: final l1,
          right: final r1,
          delegate: TrimmingParser<R>(
            left: final l2,
            right: final r2,
            delegate: final inner,
          ),
        )
        when l1.isEqualTo(l2) && r1.isEqualTo(r2)) {
      replace(parser, TrimmingParser<R>(inner, l1, r1));
    }
  }
}
