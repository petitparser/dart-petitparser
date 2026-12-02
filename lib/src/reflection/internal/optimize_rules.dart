import '../../core/parser.dart';
import '../../parser/action/flatten.dart';
import '../../parser/combinator/choice.dart';
import '../../parser/combinator/delegate.dart';
import '../../parser/combinator/settable.dart';
import '../../parser/misc/label.dart';
import '../../parser/predicate/single_character.dart';
import '../../parser/repeater/character.dart';
import '../../parser/repeater/possessive.dart';
import '../../parser/utils/failure_joiner.dart';
import '../analyzer.dart';
import '../optimize.dart';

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

class RemoveDelegate extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    if (parser is DelegateParser<R, R> &&
        (parser is SettableParser<R> || parser is LabelParser<R>)) {
      final seen = <Parser<R>>{parser};
      var target = parser.delegate;
      while (target is DelegateParser<R, R> &&
          (target is SettableParser<R> || target is LabelParser<R>) &&
          seen.add(target)) {
        target = target.delegate;
      }
      if (target != parser) {
        replace(parser, target);
      }
    }
  }
}

class RemoveDuplicate extends OptimizeRule {
  const new();

  @override
  void run<R>(Analyzer analyzer, Parser<R> parser, ReplaceParser<R> replace) {
    final other = analyzer.parsers.firstWhere((each) => parser.isEqualTo(each));
    if (parser != other) {
      replace(parser, other as Parser<R>);
    }
  }
}
